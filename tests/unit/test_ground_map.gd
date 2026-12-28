extends TestCase

var _park: ParkModel


func before_each() -> void:
	_park = ParkModel.new(34, 12)


func _place(item_id: String, cell: Vector2i) -> void:
	assert_true(_park.place(item_id, item_id, IsoGrid.size_of(Config.item(item_id)), cell))


func test_every_path_and_enclosure_has_a_ground_kind() -> void:
	for item: Dictionary in Config.items_in("path"):
		assert_true(GroundMap.PATH_KINDS.has(item["id"]), item["id"])
	for item: Dictionary in Config.items_in("enclosure"):
		assert_true(GroundMap.FLOOR_KINDS.has(item["biome"]), item["id"])


func test_textured_kinds_match_the_layer_order() -> void:
	assert_eq(GroundView.LAYER_NAMES.size(), GroundMap.Kind.MEADOW)
	assert_eq(GroundView.LAYER_NAMES[GroundMap.Kind.PLANKS], "planks")
	assert_eq(GroundView.LAYER_NAMES[GroundMap.Kind.SOIL], "soil")


func test_ground_textures_share_one_size() -> void:
	for layer_name in GroundView.LAYER_NAMES:
		assert_eq(GroundView.texture(layer_name).get_size(), Vector2(512, 512), layer_name)


func test_coverage_marks_wild_path_and_floor_cells() -> void:
	_place("path_dirt", Vector2i(12, 12))
	_place("enclosure_meadow", Vector2i(15, 15))
	var coverage := GroundMap.new(_park).coverage()
	assert_eq(coverage.get_pixel(0, 0), Color.RED)
	assert_eq(coverage.get_pixel(12, 12), Color.GREEN)
	assert_eq(coverage.get_pixel(17, 17), Color.BLUE)
	assert_eq(coverage.get_pixel(13, 13), Color.BLACK)


func test_path_kind_spreads_to_neighbours_for_soft_edges() -> void:
	_place("path_wood", Vector2i(12, 12))
	var kinds := GroundMap.new(_park).kinds()
	assert_eq(kinds.get_pixel(12, 12).r8, GroundMap.Kind.PLANKS)
	assert_eq(kinds.get_pixel(13, 12).r8, GroundMap.Kind.PLANKS)
	assert_eq(kinds.get_pixel(15, 12).r8, GroundMap.Kind.NONE)
