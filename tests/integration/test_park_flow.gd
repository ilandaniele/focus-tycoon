extends TestCase

var clock: FakeClock


func before_each() -> void:
	clock = FakeClock.new()
	GameState.reset_for_tests("user://test_park_flow/", clock)


func _fund(coins: int, nature: int = 0, xp: int = 0) -> void:
	Economy.grant("test:fund:" + GameState.new_uid("f"), {"coins": coins, "nature": nature, "xp": xp}, "test")


func _snapshot() -> String:
	return SaveCodec.checksum_of({"park": GameState.park.to_dict(), "resources": GameState.ledger.to_dict(),
		"progress": GameState.progress})


func test_buy_place_save_reload_is_identical() -> void:
	Economy.grant("starter_grant", Config.economy["starter_grant"], "tutorial")
	var bought := ParkService.buy_and_place("tree_oak", Vector2i(15, 15))
	assert_true(bought["ok"])
	assert_eq(Economy.balance("coins"), 275)
	var before := _snapshot()
	assert_true(GameState.save_now())
	GameState.load_or_new()
	assert_eq(_snapshot(), before)
	assert_eq(GameState.park.object_at(Vector2i(15, 15)), bought["uid"])
	assert_eq(Economy.balance("coins"), 275)
	assert_true(GameState.ledger.has_key("buy:" + bought["uid"]))


func test_uids_are_never_reused_after_removal_and_reload() -> void:
	_fund(100)
	var first := ParkService.buy_and_place("path_dirt", Vector2i(15, 15))
	ParkService.remove_object(first["uid"])
	GameState.save_now()
	GameState.load_or_new()
	var second := ParkService.buy_and_place("path_dirt", Vector2i(15, 15))
	assert_true(first["uid"] != second["uid"])
	assert_true(second["ok"])


func test_buy_validation_errors() -> void:
	assert_eq(ParkService.buy_and_place("tree_oak", Vector2i(15, 15))["error"], "insufficient_funds")
	_fund(5000)
	assert_eq(ParkService.buy_and_place("fountain", Vector2i(15, 15))["error"], "locked_level")
	assert_eq(ParkService.buy_and_place("tree_oak", Vector2i(0, 0))["error"], "invalid_cell")
	assert_eq(ParkService.buy_and_place("lantern_premium", Vector2i(15, 15))["error"], "premium_required")
	assert_true(ParkService.buy_and_place("tree_oak", Vector2i(15, 15))["ok"])
	assert_eq(ParkService.buy_and_place("tree_oak", Vector2i(15, 15))["error"], "invalid_cell")
	assert_eq(Economy.balance("coins"), 5000 - 25)


func test_premium_item_with_entitlement() -> void:
	GameState.progress["entitlements"].append("premium")
	var result := ParkService.buy_and_place("lantern_premium", Vector2i(15, 15))
	assert_true(result["ok"])
	assert_eq(Economy.balance("coins"), 0)


func test_pack_item_needs_its_own_pack() -> void:
	GameState.progress["entitlements"].append("premium")
	assert_eq(ParkService.buy_and_place("campfire", Vector2i(15, 15))["error"], "pack_required")
	GameState.progress["entitlements"].append("cosmetic_pack_night")
	assert_true(ParkService.buy_and_place("campfire", Vector2i(15, 15))["ok"])
	assert_eq(ParkService.buy_and_place("sled", Vector2i(16, 16))["error"], "pack_required")


func test_failed_purchase_changes_nothing() -> void:
	_fund(20)
	var result := ParkService.buy_and_place("tree_oak", Vector2i(15, 15))
	assert_false(result["ok"])
	assert_eq(Economy.balance("coins"), 20)
	assert_true(GameState.park.objects.is_empty())
	assert_true(GameState.progress["objects_placed_by_day"].is_empty())


func test_remove_refunds_half_of_coins_once() -> void:
	_fund(100)
	var uid: String = ParkService.buy_and_place("tree_oak", Vector2i(15, 15))["uid"]
	var removed := ParkService.remove_object(uid)
	assert_true(removed["ok"])
	assert_eq(removed["refund"], 12)
	assert_eq(Economy.balance("coins"), 100 - 25 + 12)
	assert_true(GameState.ledger.has_key("refund:" + uid))
	assert_false(ParkService.remove_object(uid)["ok"])
	assert_eq(Economy.balance("coins"), 87)


func test_move_object() -> void:
	_fund(100)
	var uid: String = ParkService.buy_and_place("tree_oak", Vector2i(15, 15))["uid"]
	assert_true(ParkService.move_object(uid, Vector2i(16, 16)))
	assert_false(ParkService.move_object(uid, Vector2i(0, 0)))
	assert_eq(GameState.park.object_at(Vector2i(16, 16)), uid)


func test_adopt_flow_and_errors() -> void:
	_fund(2000, 200, 250)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	assert_eq(ParkService.adopt("rabbit", "missing")["error"], "no_enclosure")
	assert_eq(ParkService.adopt("penguin", enclosure)["error"], "no_enclosure")
	assert_eq(ParkService.enclosures_for("rabbit"), [enclosure])
	assert_eq(ParkService.enclosures_for("penguin"), [])
	for index in 3:
		assert_true(ParkService.adopt("rabbit", enclosure)["ok"], "rabbit %d" % index)
	assert_eq(ParkService.adopt("rabbit", enclosure)["error"], "enclosure_full")
	assert_eq(ParkService.enclosures_for("rabbit"), [])
	assert_eq(GameState.park.animals_in(enclosure).size(), 3)
	assert_eq(ParkService.remove_object(enclosure)["error"], "enclosure_not_empty")
	assert_true(GameState.park.objects.has(enclosure))


func _cells(uid: String, added: Array[Vector2i], removed: Array[Vector2i] = []) -> Array[Vector2i]:
	return (GameState.park.cells_of(uid) + added).filter(func(cell: Vector2i) -> bool: return not removed.has(cell))


func test_shape_enclosure_spends_per_cell_and_refunds() -> void:
	_fund(269)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	assert_eq(ParkService.capacity_of(enclosure), 3)
	assert_true(ParkService.reshape(enclosure, _cells(enclosure, [Vector2i(16, 13), Vector2i(17, 13), Vector2i(16, 15)]))["ok"])
	assert_eq(Economy.balance("coins"), 0)
	assert_eq(ParkService.capacity_of(enclosure), 4)
	assert_eq(ParkService.reshape(enclosure, _cells(enclosure, [Vector2i(18, 13)]))["error"], "insufficient_funds")
	assert_eq(ParkService.reshape(enclosure, _cells(enclosure, [Vector2i(20, 13)]))["error"], "cannot_shrink")
	assert_eq(ParkService.reshape(enclosure, _cells(enclosure, [Vector2i(2, 2)]))["error"], "no_room")
	assert_eq(ParkService.reshape("missing", [Vector2i(16, 13)])["error"], "invalid_uid")
	assert_eq(ParkService.reshape(enclosure, _cells(enclosure, [], [Vector2i(16, 13)]))["error"], "cannot_shrink")
	assert_eq(ParkService.reshape(enclosure, [Vector2i(13, 13)])["error"], "too_small")
	assert_true(ParkService.reshape(enclosure, _cells(enclosure, [], [Vector2i(17, 13)]))["ok"])
	assert_eq(Economy.balance("coins"), 11)
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(GameState.park.cells_of(enclosure).size(), 11)
	assert_eq(ParkService.remove_object(enclosure)["refund"], floori((200 + 2 * 23) * 0.5))


func test_an_enclosure_never_gets_too_small_for_its_animals() -> void:
	_fund(1000, 100)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	for _i in 3:
		assert_true(ParkService.adopt("rabbit", enclosure)["ok"])
	assert_eq(ParkService.reshape(enclosure, EnclosureShape.box(Vector2i(13, 13), Vector2i(14, 15)))["error"], "animals_need_room")


func test_a_drawn_enclosure_costs_its_size_and_never_pays_back_more() -> void:
	_fund(2000, 500)
	for item: Dictionary in Config.items_in("enclosure"):
		if int(item["unlock_level"]) > Economy.level():
			assert_eq(ParkService.buy_shape(item["id"], EnclosureShape.box(Vector2i(13, 13), Vector2i(14, 14)))["error"], "locked_level")
			continue
		var before := Economy.balance("coins")
		var drawn := ParkService.buy_shape(item["id"], EnclosureShape.box(Vector2i(13, 13), Vector2i(14, 14)))
		assert_true(drawn["ok"], item["id"])
		ParkService.remove_object(drawn["uid"])
		assert_true(Economy.balance("coins") < before)


func test_adopt_requires_level_and_funds() -> void:
	_fund(200, 10)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	assert_eq(ParkService.adopt("beaver", enclosure)["error"], "locked_level")
	assert_eq(ParkService.adopt("rabbit", enclosure)["error"], "insufficient_funds")
	_fund(100)
	assert_true(ParkService.adopt("rabbit", enclosure)["ok"])
	assert_eq(Economy.balance("coins"), 200 - 200 + 100 - 50)
	assert_eq(Economy.balance("nature"), 10 - 10 + 30)


func test_buy_expansion() -> void:
	_fund(5000)
	assert_eq(ParkService.buy_expansion("expand_1")["error"], "locked_level")
	_fund(0, 0, 250)
	assert_true(ParkService.buy_expansion("expand_1")["ok"])
	assert_eq(GameState.park.unlocked_size, 16)
	assert_eq(ParkService.buy_expansion("expand_1")["error"], "already_owned")
	assert_true(ParkService.buy_and_place("path_dirt", Vector2i(9, 9))["ok"])
	assert_eq(Economy.balance("coins"), 5000 - 800 - 3)


func test_expansion_survives_reload() -> void:
	_fund(1000, 0, 250)
	ParkService.buy_expansion("expand_1")
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(GameState.park.unlocked_size, 16)
	assert_eq(ParkService.buy_expansion("expand_1")["error"], "already_owned")


func test_level_up_signal_lists_unlocked_ids() -> void:
	var seen: Array = []
	var on_level_up := func(level: int, unlocked: Array) -> void: seen.append([level, unlocked])
	Economy.level_up.connect(on_level_up)
	_fund(0, 0, 100)
	Economy.level_up.disconnect(on_level_up)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0][0], 2)
	assert_true(seen[0][1].has("penguin"))
	assert_true(seen[0][1].has("path_stone"))


func test_first_animal_achievement_is_granted_once() -> void:
	_fund(1000, 100)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	var nature_before := Economy.balance("nature")
	ParkService.adopt("rabbit", enclosure)
	assert_true(GameState.progress["achievements"].has("first_animal"))
	assert_eq(Economy.balance("nature"), nature_before - 10 + 30)
	ParkService.adopt("rabbit", enclosure)
	assert_eq(Economy.balance("nature"), nature_before - 20 + 30)


func test_rename_animal_requires_premium_and_persists() -> void:
	_fund(2000, 200, 250)
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	var animal: String = ParkService.adopt("rabbit", enclosure)["uid"]
	assert_eq(ParkService.rename_animal(animal, "Pelusa")["error"], "premium_required")
	assert_eq(GameState.park.animal_name(animal), "")
	GameState.progress["entitlements"].append("premium")
	assert_eq(ParkService.rename_animal("missing", "Pelusa")["error"], "invalid_uid")
	assert_true(ParkService.rename_animal(animal, "Pelusa")["ok"])
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(GameState.park.animal_name(animal), "Pelusa")


func test_enclosure_sheet_lists_named_residents() -> void:
	_fund(2000, 200, 250)
	GameState.progress["entitlements"].append("premium")
	var enclosure: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(13, 13))["uid"]
	var named: String = ParkService.adopt("rabbit", enclosure)["uid"]
	ParkService.adopt("rabbit", enclosure)
	ParkService.rename_animal(named, "Pelusa")
	var host := Control.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	var sheet := ObjectSheet.open(host, null, enclosure)
	var texts: Array = sheet.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	host.free()
	assert_true(texts.has(UIKit.fmt("animal_name.with_species", ["Pelusa", UIKit.t("species.rabbit")])))
	assert_true(texts.has(UIKit.t("species.rabbit")))
