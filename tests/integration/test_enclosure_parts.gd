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
	assert_true(ParkService.move_part(_uid, "detail:0", _corner() + Vector2i(2, 0)))


func test_the_sign_stays_on_the_front_edge() -> void:
	assert_eq(_offset(EnclosureParts.SIGN), Vector2(1, 2))
	assert_false(ParkService.move_part(_uid, EnclosureParts.SIGN, _corner() + Vector2i(1, 1)))
	assert_true(ParkService.move_part(_uid, EnclosureParts.SIGN, _corner() + Vector2i(0, 2)))
	assert_true(ParkService.add_enclosure_cell(_uid, _corner() + Vector2i(0, 3))["ok"])
	assert_eq(_offset(EnclosureParts.SIGN), Vector2(1, 2))


func test_pieces_move_with_the_enclosure_and_survive_a_removed_cell() -> void:
	var extra := _corner() + Vector2i(3, 0)
	ParkService.add_enclosure_cell(_uid, extra)
	assert_true(ParkService.move_part(_uid, "decor:0", extra))
	assert_true(ParkService.remove_enclosure_cell(_uid, extra)["ok"])
	assert_eq(_offset("decor:0"), Vector2.ZERO)


func test_every_piece_has_a_name_and_a_picture() -> void:
	for item: Dictionary in Config.items_in("enclosure"):
		for part in EnclosureParts.ids(item, EnclosureParts.DECOR) + EnclosureParts.ids(item, EnclosureParts.DETAIL):
			var key := EnclosureParts.art_key(item, part)
			assert_true(ArtRegistry.get_texture(key) != null, key)
			assert_false(UIKit.t("item." + key.get_file()).begins_with("item."), key)


func test_the_world_marks_the_tapped_piece_and_changes_style() -> void:
	var world: ParkWorld = load("res://scenes/world/park_world.tscn").instantiate()
	Engine.get_main_loop().root.add_child(world)
	var tapped: Array = []
	world.object_tapped.connect(func(uid: String, part: String) -> void: tapped.append([uid, part]))
	world._on_tapped(EnclosureView.spot(world._ground, GameState.park.objects[_uid], "decor:0") - Vector2(0, 14))
	assert_eq(tapped, [[_uid, "decor:0"]])
	for part: String in ["", "border", "sign", "decor:1", "detail:0"]:
		world.select(_uid, part)
		assert_true(world._marker.visible)
	world.deselect()
	assert_false(world._marker.visible)
	world.begin_move_part(_uid, "decor:0")
	world._move_ghost_to(_corner() + Vector2i(1, 1))
	assert_true(world.confirm_placement()["ok"])
	assert_eq(_offset("decor:0"), Vector2(1, 1))
	GameState.set_setting("park_style", "forest")
	assert_false(world._objects[_uid]._parts.has(EnclosureParts.SIGN))
	world.queue_free()
