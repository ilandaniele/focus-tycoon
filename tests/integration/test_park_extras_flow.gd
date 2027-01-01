extends TestCase


func before_each() -> void:
	GameState.reset_for_tests("user://test_park_extras/", FakeClock.new())
	GameState.progress["tutorial_done"] = true


func _rich() -> void:
	Economy.grant("rich", {"coins": 5000, "nature": 500, "xp": 900000}, "test")


func _build(item_id: String, cell: Vector2i) -> Dictionary:
	return ParkService.buy_and_place(item_id, cell)


func test_the_gift_comes_once_a_day_and_a_day_away_loses_nothing() -> void:
	var coins := Economy.balance("coins")
	assert_eq(Economy.claim_daily_gift()["reward"], Config.rewards["daily_gift"][0])
	assert_eq(Economy.balance("coins"), coins + 20)
	assert_false(Economy.claim_daily_gift()["ok"])
	(GameState.clock as FakeClock).advance(4 * DayKey.SECONDS_PER_DAY)
	assert_eq(Economy.daily_gift_number(), 1)


func test_tips_stop_at_the_daily_most() -> void:
	var coins := Economy.balance("coins")
	var most := int(Config.economy["tips"]["daily_most"])
	for attempt in most + 5:
		Economy.collect_tip()
	assert_eq(Economy.balance("coins"), coins + most * int(Config.economy["tips"]["coins"]))


func test_the_first_park_is_not_empty_and_does_not_count_as_built() -> void:
	GameState.progress["tutorial_done"] = false
	ParkService.lay_starter_park()
	var park := GameState.park
	assert_eq(park.objects.size(), Config.economy["starter_park"].size(), "every piece fits")
	assert_eq(Economy.totals()["objects_total"], 0)
	assert_eq(ParkService.refund_for(park.objects.keys()[0]), 0)
	ParkService.lay_starter_park()
	assert_eq(park.objects.size(), Config.economy["starter_park"].size(), "only once")


func test_a_cabin_grows_two_levels_and_keeps_them_in_the_save() -> void:
	_rich()
	var uid: String = _build("cabin", Vector2i(14, 14))["uid"]
	var coins := Economy.balance("coins")
	assert_true(ParkService.upgrade(uid)["ok"])
	assert_eq(Economy.balance("coins"), coins - 250)
	assert_true(ParkService.upgrade(uid)["ok"])
	assert_false(ParkService.upgrade(uid)["ok"])
	var saved := ParkModel.from_dict(JSON.parse_string(JSON.stringify(GameState.park.to_dict())))
	assert_eq(saved.level_of(uid), 3)
	assert_eq(ArtRegistry.entry_key(saved.objects[uid]), "objects/cabin_3")


func test_an_upgrade_needs_the_coins() -> void:
	GameState.park.place("o_x", "cabin", Vector2i(2, 2), Vector2i(14, 14))
	assert_eq(ParkService.upgrade("o_x")["error"], "insufficient_funds")
	assert_eq(GameState.park.level_of("o_x"), 1)


func test_found_ornaments_cannot_be_bought_and_are_placed_once() -> void:
	_rich()
	assert_eq(_build("ancient_egg", Vector2i(14, 14))["error"], "not_found")
	Economy._keep_find("ancient_egg")
	assert_true(_build("ancient_egg", Vector2i(14, 14))["ok"])
	assert_eq(_build("ancient_egg", Vector2i(16, 14))["error"], "already_placed")


func test_seasonal_items_are_sold_only_in_season() -> void:
	_rich()
	assert_eq(_build("christmas_tree", Vector2i(14, 14))["error"], "out_of_season")


func test_the_tree_of_hours_grows_with_focus() -> void:
	_rich()
	var uid: String = _build("wisdom_tree", Vector2i(14, 14))["uid"]
	assert_eq(ParkService.growth_scale(uid), ParkService.SAPLING_SCALE)
	assert_true(ParkService.hours_growth(_build("bonfire", Vector2i(18, 18))["uid"]).is_empty())


func test_the_tutorial_always_happens_by_day() -> void:
	(GameState.clock as FakeClock).t = 1_798_761_600
	assert_true(SkyView.is_night())
	GameState.progress["tutorial_done"] = false
	assert_false(SkyView.is_night())
	assert_eq(SkyView.shade(), Color.WHITE)
