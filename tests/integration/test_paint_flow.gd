extends TestCase

var _world: ParkWorld


func before_each() -> void:
	GameState.reset_for_tests("user://test_paint_flow/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	_world = load("res://scenes/world/park_world.tscn").instantiate()
	Engine.get_main_loop().root.add_child(_world)


func after_each() -> void:
	_world.free()


func _fund(coins: int, xp: int = 0) -> void:
	Economy.grant("test:fund", {"coins": coins, "xp": xp}, "test")


func _plant_cells() -> Array:
	return GameState.park.objects.values().map(func(entry: Dictionary) -> Vector2i: return entry["cell"])


func test_plants_keep_placing_in_a_row_until_done() -> void:
	_fund(100)
	_world.begin_placement("flowers_red")
	assert_eq(_world.placement_cancel_key(), "ui.cancel")
	for step in 3:
		assert_true(_world.confirm_placement()["ok"])
	var cells := _plant_cells()
	assert_eq(cells.size(), 3)
	assert_eq(cells[1] - cells[0], cells[2] - cells[1])
	assert_eq(_world.placement_cancel_key(), "build.done")
	_world.cancel_placement()
	assert_eq(_world.placement_cancel_key(), "ui.cancel")
	assert_eq(GameState.park.objects.size(), 3)


func test_painting_stops_when_coins_run_out() -> void:
	_fund(20)
	_world.begin_placement("flowers_red")
	assert_true(_world.confirm_placement()["ok"])
	assert_false(_world.confirm_placement()["ok"])
	assert_eq(GameState.park.objects.size(), 1)


func test_single_items_and_tutorial_do_not_repeat() -> void:
	_fund(500)
	_world.begin_placement("bench")
	_world.confirm_placement()
	assert_false(_world.confirm_placement()["ok"])
	GameState.progress["tutorial_done"] = false
	_world.begin_placement("flowers_red")
	_world.confirm_placement()
	assert_false(_world.confirm_placement()["ok"])


func test_neighbour_hedges_change_shape_and_go_back() -> void:
	_fund(100)
	var first: String = ParkService.buy_and_place("hedge", Vector2i(15, 15))["uid"]
	var alone: Texture2D = _world._objects[first].texture
	var second: String = ParkService.buy_and_place("hedge", Vector2i(16, 15))["uid"]
	assert_eq(_world._objects[first].texture, ArtRegistry.get_texture("objects/hedge_1"))
	assert_eq(_world._objects[second].texture, ArtRegistry.get_texture("objects/hedge_2"))
	ParkService.remove_object(second)
	assert_eq(_world._objects[first].texture, alone)


func test_flowers_get_a_bed_that_follows_them() -> void:
	_fund(100)
	var paths: TileMapLayer = _world.get_node("Beds")
	var uid: String = ParkService.buy_and_place("flowers_red", Vector2i(15, 15))["uid"]
	assert_true(paths.get_cell_source_id(Vector2i(15, 15)) != -1)
	ParkService.move_object(uid, Vector2i(12, 12))
	assert_eq(paths.get_cell_source_id(Vector2i(15, 15)), -1)
	assert_true(paths.get_cell_source_id(Vector2i(12, 12)) != -1)
	ParkService.remove_object(uid)
	assert_eq(paths.get_cell_source_id(Vector2i(12, 12)), -1)


func test_mirroring_is_kept_when_placing_and_when_moving() -> void:
	_fund(500)
	_world.begin_placement("bench")
	assert_true(_world.can_mirror_placement())
	_world.mirror_placement()
	var uid: String = _world.confirm_placement()["uid"]
	assert_true(GameState.park.is_flipped(uid))
	_world.select(uid)
	var from := _world._ground.map_to_local(GameState.park.objects[uid]["cell"])
	assert_true(_world._grab(from))
	_world._on_dragged(from + IsoGrid.offset_of(Vector2(1, 0)))
	_world._editor.release()
	assert_true(GameState.park.is_flipped(uid))
	var host := Control.new()
	_world.get_tree().root.add_child(host)
	ObjectSheet.open(host, _world, uid)._mirror()
	host.free()
	assert_false(GameState.park.is_flipped(uid))


func test_paths_hedges_and_enclosures_cannot_be_mirrored() -> void:
	for item_id in ["path_dirt", "hedge", "enclosure_meadow"]:
		_world.begin_placement(item_id)
		assert_false(_world.can_mirror_placement(), item_id)
