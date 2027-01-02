extends TestCase

const CATALOG := {
	"rose": {"bed": "soil"}, "daisy": {"bed": "soil"}, "lily": {"bed": "water"}, "bench": {},
}


func _park(items: Dictionary) -> ParkModel:
	var park := ParkModel.new(10, 10)
	for cell: Vector2i in items:
		park.place(str(cell), items[cell], Vector2i.ONE, cell)
	return park


func test_groups_only_hold_items_with_the_field() -> void:
	var beds := CellJoin.groups(_park({Vector2i(1, 1): "rose", Vector2i(2, 1): "bench"}), CATALOG, "bed")
	assert_eq(beds, {Vector2i(1, 1): "soil"})


func test_neighbours_of_the_same_group_join() -> void:
	var beds := CellJoin.groups(_park({Vector2i(1, 1): "rose", Vector2i(2, 1): "daisy", Vector2i(1, 2): "rose"}), CATALOG, "bed")
	assert_eq(CellJoin.mask(Vector2i(1, 1), beds), 0b0101)
	assert_eq(CellJoin.mask(Vector2i(2, 1), beds), 0b0010)
	assert_eq(CellJoin.mask(Vector2i(1, 2), beds), 0b1000)


func test_different_groups_stay_apart() -> void:
	var beds := CellJoin.groups(_park({Vector2i(1, 1): "rose", Vector2i(2, 1): "lily"}), CATALOG, "bed")
	assert_eq(CellJoin.mask(Vector2i(1, 1), beds), 0)


func test_every_joining_item_has_art_for_each_shape() -> void:
	for item: Dictionary in Config.catalog.values():
		if item.has("joins"):
			for mask in range(1, CellJoin.MASK_COUNT):
				var path := "res://assets/%s.png" % ArtRegistry.joined_key(item["id"], mask)
				assert_true(ResourceLoader.exists(path), path)


func test_every_bed_type_has_tiles() -> void:
	for item: Dictionary in Config.catalog.values():
		if item.has("bed"):
			assert_true(BedTiles.BED_TYPES.has(item["bed"]) or item["bed"] == GroundMap.WATER_BED, item["id"])
