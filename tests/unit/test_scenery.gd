extends TestCase

const MAP_SIDE := 20


func _cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in MAP_SIDE:
		for y in MAP_SIDE:
			cells.append(Vector2i(x, y))
	return cells


func _cover_seen(unlocked: bool) -> Dictionary:
	var seen := {}
	for cell in _cells():
		for piece in Scenery.cover_pieces(cell, unlocked, false):
			seen[piece["key"]] = true
	return seen


func test_cover_is_stable_per_cell() -> void:
	for cell in _cells():
		assert_eq(Scenery.cover_pieces(cell, true, false), Scenery.cover_pieces(cell, true, false))


func test_open_and_wild_ground_grow_their_own_cover() -> void:
	assert_eq(_cover_seen(true).size(), Scenery.OPEN_COVER.size())
	assert_eq(_cover_seen(false).size(), Scenery.WILD_COVER.size())
	assert_false(_cover_seen(true).has("cover/toadstools"))


func test_cover_stays_inside_its_cell() -> void:
	for cell in _cells():
		for piece in Scenery.cover_pieces(cell, true, true):
			var offset: Vector2 = piece["offset"]
			assert_true(absf(offset.x) / 64.0 + absf(offset.y) / 32.0 < 1.0, str(cell))


func test_cells_near_open_ground_never_get_tall_props() -> void:
	for cell in _cells():
		assert_false(Scenery.TALL_PROPS.has(Scenery.prop_key(cell, true)), str(cell))


func test_wild_cells_get_a_mix_of_props_and_empty_ground() -> void:
	var kinds := {}
	for cell in _cells():
		kinds[Scenery.prop_key(cell, false)] = true
	assert_true(kinds.has(""))
	assert_true(kinds.has("objects/tree_pine"))
	assert_true(kinds.has("objects/fern"))


func test_every_cover_key_has_art() -> void:
	for key in Scenery.cover_keys():
		assert_true(ResourceLoader.exists("res://assets/%s.png" % key), key)
