extends TestCase

const CELL := Vector2i(15, 15)


func before_each() -> void:
	GameState.reset_for_tests("user://test_growth_flow/", FakeClock.new())
	_grant({"coins": 5000, "nature": 500, "xp": 300})


func _grant(delta: Dictionary) -> void:
	Economy.grant("test:" + GameState.new_uid("g"), delta, "test")


func _first_stage_xp(kind: String) -> int:
	return int(Config.economy["growth"][kind]["stage_xp"][0])


func _full_xp(kind: String) -> int:
	return int(Config.economy["growth"][kind]["stage_xp"].back())


func _adopt_rabbit() -> String:
	var enclosure := ParkService.buy_and_place("enclosure_meadow", CELL)
	return ParkService.adopt("rabbit", enclosure["uid"])["uid"]


func test_a_new_plant_starts_small_and_grows_with_earned_xp() -> void:
	var uid: String = ParkService.buy_and_place("tree_oak", CELL)["uid"]
	assert_eq(ParkService.growth_of(uid)["stage"], 0)
	assert_true(ParkService.growth_of(uid)["scale"] < 1.0)
	_grant({"xp": _first_stage_xp("plant")})
	assert_eq(ParkService.growth_of(uid)["stage"], 1)
	_grant({"xp": _full_xp("plant")})
	assert_near(ParkService.growth_of(uid)["scale"], 1.0)
	assert_eq(ParkService.growth_of(uid)["xp_left"], 0)


func test_a_new_animal_starts_as_a_baby_and_grows_with_earned_xp() -> void:
	var uid := _adopt_rabbit()
	assert_eq(ParkService.growth_of(uid)["stage"], 0)
	_grant({"xp": _full_xp("animal")})
	assert_near(ParkService.growth_of(uid)["scale"], 1.0)


func test_spending_and_moving_do_not_change_growth() -> void:
	var uid: String = ParkService.buy_and_place("tree_oak", CELL)["uid"]
	_grant({"xp": _first_stage_xp("plant")})
	var before := ParkService.growth_of(uid)
	ParkService.buy_and_place("bench", Vector2i(12, 12))
	ParkService.move_object(uid, Vector2i(18, 18))
	assert_eq(ParkService.growth_of(uid), before)


func test_growth_survives_save_and_reload() -> void:
	var plant: String = ParkService.buy_and_place("tree_oak", Vector2i(20, 20))["uid"]
	var animal := _adopt_rabbit()
	_grant({"xp": _first_stage_xp("plant")})
	var before := [ParkService.growth_of(plant), ParkService.growth_of(animal)]
	GameState.save_now()
	GameState.load_or_new()
	assert_eq([ParkService.growth_of(plant), ParkService.growth_of(animal)], before)


func test_parks_saved_before_growth_existed_stay_full_size() -> void:
	GameState.park.place("old_o", "tree_oak", Vector2i.ONE, CELL)
	GameState.park.place("old_e", "enclosure_meadow", Vector2i(3, 3), Vector2i(18, 18))
	GameState.park.add_animal("old_a", "rabbit", "old_e")
	assert_true(ParkService.growth_of("old_o").is_empty())
	assert_true(ParkService.growth_of("old_a").is_empty())
	assert_near(ParkService.growth_scale("old_o"), 1.0)


func test_things_that_are_not_alive_do_not_grow() -> void:
	for item_id: String in ["bench", "stump_moss", "log_fallen"]:
		var uid: String = ParkService.buy_and_place(item_id, GameState.park.nearest_free_cell(Vector2i.ONE, CELL))["uid"]
		assert_true(ParkService.growth_of(uid).is_empty(), item_id)
		assert_near(ParkService.starting_scale(item_id), 1.0)


func test_it_counts_what_grew_with_the_xp_of_a_session() -> void:
	ParkService.buy_and_place("tree_oak", Vector2i(20, 20))
	ParkService.buy_and_place("bench", Vector2i(12, 12))
	_adopt_rabbit()
	assert_eq(ParkService.grown_with(0), {"plant": 0, "animal": 0})
	_grant({"xp": _first_stage_xp("plant")})
	assert_eq(ParkService.grown_with(_first_stage_xp("plant")), {"plant": 1, "animal": 0})
	_grant({"xp": _full_xp("animal")})
	assert_eq(ParkService.grown_with(_full_xp("animal")), {"plant": 1, "animal": 1})
	assert_eq(ParkService.grown_with(1), {"plant": 0, "animal": 0})


func test_the_summary_says_what_grew() -> void:
	ParkService.buy_and_place("tree_oak", Vector2i(20, 20))
	var xp := _first_stage_xp("plant")
	_grant({"xp": xp})
	var host := Control.new()
	Engine.get_main_loop().root.add_child(host)
	var entry := {"kind": "focus", "record": {"status": "completed", "effective_min": float(xp)}, "reward": {"xp": xp}}
	var texts := SummaryDialog.show_entries(host, [entry]).body.get_children().map(func(node: Node) -> String: return node.text if node is Label else "")
	assert_true(texts.has(UIKit.fmt("summary.grew_plant_one", [1])))
	assert_true(not texts.has(UIKit.fmt("summary.grew_animal", [0])))
	host.free()


func test_the_park_shows_the_grown_size() -> void:
	var world: ParkWorld = load("res://scenes/world/park_world.tscn").instantiate()
	Engine.get_main_loop().root.add_child(world)
	GameState.set_setting("reduce_motion", true)
	var plant: String = ParkService.buy_and_place("tree_oak", Vector2i(20, 20))["uid"]
	var animal := _adopt_rabbit()
	assert_near(world._objects[plant].scale.x, ParkService.growth_scale(plant))
	assert_true(world._objects[plant].scale.x < 1.0)
	assert_true(world._actors[animal].scale.x < 1.0)
	_grant({"xp": _full_xp("animal") + _full_xp("plant")})
	assert_near(world._objects[plant].scale.x, 1.0)
	assert_near(world._actors[animal].scale.x, 1.0)
	world.free()
