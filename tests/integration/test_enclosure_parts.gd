extends TestCase

var _uid := ""
var _item: Dictionary


func before_each() -> void:
	GameState.reset_for_tests("user://test_enclosure_parts/", FakeClock.new())
	Economy.grant("seed", {"coins": 5000, "nature": 500}, "test")
	_uid = ParkService.buy_and_place("enclosure_meadow", GameState.park.nearest_free_cell(Vector2i(3, 3), Vector2i(15, 15)))["uid"]
	_item = Config.item("enclosure_meadow")


func _offset(part: String) -> Vector2:
	return EnclosureParts.offset(_item, GameState.park.objects[_uid], part)


func _grow(offset: Vector2i) -> Dictionary:
	return ParkService.reshape(_uid, GameState.park.cells_of(_uid) + ([_corner() + offset] as Array[Vector2i]))


func _corner() -> Vector2i:
	return GameState.park.objects[_uid]["cell"]


func test_a_plant_moves_alone_and_is_saved() -> void:
	assert_true(ParkService.move_part(_uid, "decor:0", _corner() + Vector2i(1, 1)))
	assert_eq(_offset("decor:0"), Vector2(1, 1))
	assert_eq(_offset("decor:1"), Vector2(2, 0))
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(_offset("decor:0"), Vector2(1, 1))


func test_pieces_stay_inside_and_apart() -> void:
	assert_false(ParkService.move_part(_uid, "decor:0", _corner() + Vector2i(2, 0)))
	assert_false(ParkService.move_part(_uid, "decor:0", _corner() + Vector2i(3, 0)))
	assert_false(ParkService.move_part(_uid, EnclosureParts.BORDER, _corner()))
	assert_false(ParkService.move_part(_uid, "detail:0", _corner() + Vector2i(2, 0)), "the trough stands on its own cell")
	assert_true(ParkService.move_part(_uid, "detail:1", _corner() + Vector2i(2, 0)))


func test_the_sign_stays_on_the_front_edge() -> void:
	assert_eq(_offset(EnclosureParts.SIGN), Vector2(1, 2))
	assert_false(ParkService.move_part(_uid, EnclosureParts.SIGN, _corner() + Vector2i(1, 1)))
	assert_true(ParkService.move_part(_uid, EnclosureParts.SIGN, _corner() + Vector2i(0, 2)))
	assert_true(_grow(Vector2i(0, 3))["ok"])
	assert_eq(_offset(EnclosureParts.SIGN), Vector2(1, 2))


func test_pieces_move_with_the_enclosure_and_survive_a_removed_cell() -> void:
	var extra := _corner() + Vector2i(3, 0)
	_grow(Vector2i(3, 0))
	assert_true(ParkService.move_part(_uid, "decor:0", extra))
	var cells := GameState.park.cells_of(_uid)
	cells.erase(extra)
	assert_true(ParkService.reshape(_uid, cells)["ok"])
	assert_eq(_offset("decor:0"), Vector2.ZERO)


func test_every_piece_has_a_name_and_a_picture() -> void:
	for item: Dictionary in Config.items_in("enclosure"):
		for part in EnclosureParts.ids(item, EnclosureParts.DECOR) + EnclosureParts.ids(item, EnclosureParts.DETAIL):
			var key := EnclosureParts.art_key(item, part)
			assert_true(ArtRegistry.get_texture(key) != null, key)
			assert_false(UIKit.t("item." + key.get_file()).begins_with("item."), key)


func _open_world() -> ParkWorld:
	var world: ParkWorld = load("res://scenes/world/park_world.tscn").instantiate()
	Engine.get_main_loop().root.add_child(world)
	return world


func _pull(world: ParkWorld, from: Vector2, steps: Vector2) -> void:
	assert_true(world._grab(from))
	world._on_dragged(from + IsoGrid.offset_of(steps) * 0.5)
	world._on_dragged(from + IsoGrid.offset_of(steps))
	world._editor.release()


func _handle(world: ParkWorld, side: Vector2i) -> Vector2:
	var runs := EnclosureShape.runs(GameState.park.cells_of(_uid))
	return SelectionMarker.handle_at(world._ground, runs.filter(func(run: Dictionary) -> bool: return run["side"] == side)[0])


func test_a_tap_marks_a_piece_and_the_barrier_marks_the_whole_enclosure() -> void:
	var world := _open_world()
	var tapped: Array = []
	world.object_tapped.connect(func(uid: String, part: String) -> void: tapped.append([uid, part]))
	world._on_tapped(EnclosureView.spot(world._ground, GameState.park.objects[_uid], "decor:0") - Vector2(0, 14))
	var hits: Array = world._objects[_uid]._parts[EnclosureParts.BORDER].map(func(fence: Sprite2D) -> String:
		return world._object_hit(world._objects[_uid], fence.global_position - Vector2(0, 2)).get("part", "none"))
	assert_true(hits.has(EnclosureParts.WHOLE))
	assert_false(hits.has(EnclosureParts.BORDER))
	assert_eq(tapped, [[_uid, "decor:0"]])
	for part: String in ["", "sign", "decor:1", "detail:0"]:
		world.select(_uid, part)
		assert_true(world._marker.visible)
	world.deselect()
	assert_false(world._marker.visible)
	world.free()


func test_a_piece_is_dragged_to_its_new_spot() -> void:
	var world := _open_world()
	world.select(_uid, "decor:0")
	_pull(world, EnclosureView.spot(world._ground, GameState.park.objects[_uid], "decor:0"), Vector2(1, 1))
	assert_eq(_offset("decor:0"), Vector2(1, 1))
	GameState.set_setting("park_style", "forest")
	assert_false(world._objects[_uid]._parts.has(EnclosureParts.SIGN))
	world.free()


func test_dragging_the_middle_moves_the_enclosure_with_its_shape() -> void:
	_grow(Vector2i(3, 0))
	var before := GameState.park.cells_of(_uid)
	ParkService.adopt("rabbit", _uid)
	var world := _open_world()
	world.select(_uid)
	_pull(world, world._ground.map_to_local(_corner() + Vector2i(1, 1)), Vector2(-1, 1))
	assert_eq(GameState.park.cells_of(_uid), before.map(func(cell: Vector2i) -> Vector2i: return cell + Vector2i(-1, 1)))
	var rabbit: AnimalActor = world._actors.values()[0]
	assert_eq(GameState.park.object_at(IsoGrid.cell_at(world._ground, rabbit.position)), _uid, "animals travel with their enclosure")
	world.free()


func test_dragging_a_handle_stretches_the_side_and_charges_once() -> void:
	var world := _open_world()
	world.select(_uid)
	var coins := Economy.balance("coins")
	_pull(world, _handle(world, Vector2i.RIGHT), Vector2(2, 0))
	assert_eq(GameState.park.cells_of(_uid).size(), 15)
	assert_eq(Economy.balance("coins"), coins - 6 * 23)
	world.select(_uid)
	_pull(world, _handle(world, Vector2i.RIGHT), Vector2(-3, 0))
	assert_eq(GameState.park.cells_of(_uid).size(), 6)
	world.free()


func test_a_drag_that_cannot_be_built_changes_nothing() -> void:
	var world := _open_world()
	world.select(_uid)
	var errors: Array = []
	world.edit_finished.connect(func(result: Dictionary) -> void: errors.append(result["error"]))
	var before: Dictionary = GameState.park.objects[_uid].duplicate(true)
	_pull(world, _handle(world, Vector2i.DOWN), Vector2(0, -2))
	assert_eq(errors, ["too_small"])
	assert_true(world._grab(_handle(world, Vector2i.DOWN)))
	world._on_dragged(_handle(world, Vector2i.DOWN) + IsoGrid.offset_of(Vector2(0, 2)))
	world._editor.cancel()
	assert_eq(GameState.park.objects[_uid], before)
	world.free()


func test_drawing_builds_an_enclosure_of_any_size() -> void:
	var world := _open_world()
	var start := GameState.park.nearest_free_cell(Vector2i(4, 2), Vector2i(12, 20))
	var coins := Economy.balance("coins")
	world.begin_draw("enclosure_meadow")
	assert_true(world.is_drawing())
	_pull(world, world._ground.map_to_local(start), Vector2(3, 1))
	assert_false(world.is_drawing())
	var uid := GameState.park.object_at(start)
	assert_eq(GameState.park.cells_of(uid).size(), 8)
	assert_eq(Economy.balance("coins"), coins - (200 - 23))
	assert_true(world._objects.has(uid))
	world.free()


func _plant_beside() -> Dictionary:
	var spot := _corner() + Vector2i(3, 1)
	return {"uid": ParkService.buy_and_place("fern", spot)["uid"], "cell": spot}


func test_stretching_the_barrier_takes_plants_inside() -> void:
	var fern := _plant_beside()
	var world := _open_world()
	world.select(_uid)
	_pull(world, _handle(world, Vector2i.RIGHT), Vector2(1, 0))
	assert_eq(GameState.park.cells_of(_uid).size(), 12, "the plant leaves no hole in the enclosure")
	assert_eq(GameState.park.yard_at(fern["cell"]), _uid)
	assert_eq(GameState.park.object_at(fern["cell"]), fern["uid"])
	assert_eq(GameState.park.guests_in(_uid), [fern["uid"]] as Array[String])
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(GameState.park.guests_in(_uid), [fern["uid"]] as Array[String], "still inside after loading")
	world.free()


func test_plants_inside_travel_with_the_enclosure() -> void:
	var spot := _corner() + Vector2i(1, 1)
	var fern: String = ParkService.buy_and_place("fern", spot)["uid"]
	var world := _open_world()
	world.select(_uid)
	_pull(world, world._ground.map_to_local(spot), Vector2(-1, 1))
	assert_eq(GameState.park.objects[fern]["cell"], spot + Vector2i(-1, 1))
	assert_eq(GameState.park.object_at(spot + Vector2i(-1, 1)), fern)
	world.free()


func test_a_plant_pushes_the_piece_that_was_on_its_spot() -> void:
	var spot := _corner() + Vector2i(_offset("decor:0"))
	assert_true(ParkService.buy_and_place("fern", spot)["ok"])
	assert_true(_corner() + Vector2i(_offset("decor:0")) != spot)
	assert_false(ParkService.can_move_part(_uid, "decor:1", spot), "and it cannot come back on top")


func test_buildings_and_paths_stay_outside() -> void:
	assert_false(GameState.park.can_place(Vector2i.ONE, _corner(), "path_dirt"))
	assert_false(GameState.park.can_place(Vector2i.ONE, _corner(), "ice_cream_cart"))
	assert_false(GameState.park.can_place(Vector2i(3, 3), _corner(), "enclosure_forest"))
