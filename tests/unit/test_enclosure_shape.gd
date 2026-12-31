extends TestCase


func _square() -> Array[Vector2i]:
	return EnclosureShape.box(Vector2i(5, 5), Vector2i(7, 7))


func _right_side(cells: Array[Vector2i]) -> Dictionary:
	return EnclosureShape.runs(cells).filter(func(run: Dictionary) -> bool: return run["side"] == Vector2i.RIGHT)[0]


func test_a_box_works_in_any_direction() -> void:
	assert_eq(EnclosureShape.box(Vector2i(7, 7), Vector2i(5, 6)).size(), 6)


func test_a_square_has_four_sides_and_a_notch_adds_more() -> void:
	var cells := _square()
	assert_eq(EnclosureShape.runs(cells).size(), 4)
	cells.erase(Vector2i(7, 7))
	assert_eq(EnclosureShape.runs(cells).size(), 6)


func test_a_side_stretches_out_and_in() -> void:
	var cells := _square()
	var side := _right_side(cells)
	assert_eq(EnclosureShape.stretched(cells, side, 2).size(), 15)
	assert_eq(EnclosureShape.stretched(cells, side, 0).size(), 9)
	assert_eq(EnclosureShape.stretched(cells, side, -1).size(), 6)
	assert_eq(EnclosureShape.stretched(cells, side, -3).size(), 0)


func test_pulling_the_barrier_adds_a_free_piece_and_pushing_bites_one() -> void:
	var cells := _square()
	var grown := EnclosureShape.sculpted(cells, Vector2i(7, 6), Vector2i.RIGHT, Vector2i(9, 7))
	assert_eq(grown.size(), 13)
	assert_true(grown.has(Vector2i(9, 7)))
	var bitten := EnclosureShape.sculpted(cells, Vector2i(7, 6), Vector2i.RIGHT, Vector2i(6, 6))
	assert_eq(bitten.size(), 8)
	assert_false(bitten.has(Vector2i(7, 6)))


func test_loose_cells_are_found() -> void:
	var cells := _square()
	assert_true(EnclosureShape.is_connected_shape(cells))
	cells.append(Vector2i(10, 10))
	assert_false(EnclosureShape.is_connected_shape(cells))
	assert_eq(EnclosureShape.joined(cells, Vector2i(5, 5)).size(), 9)


func test_every_piece_gets_its_own_spot_inside_any_outline() -> void:
	for item: Dictionary in Config.items_in("enclosure"):
		for to: Vector2i in [Vector2i(5, 8), Vector2i(6, 6), Vector2i(12, 5), Vector2i(10, 10)]:
			var cells := EnclosureShape.box(Vector2i(5, 5), to)
			var blank := ParkService.blank_entry("x", item["id"], Vector2i(5, 5))
			var entry := EnclosureShape.entry_for(item, blank, cells)
			assert_eq(ParkModel.entry_cells(entry, entry["cell"]).size(), cells.size())
			var plants := EnclosureParts.standing_cells(item, entry)
			for cell in plants:
				assert_true(cells.has(cell), "%s %s" % [item["id"], cell])
				assert_eq(plants.count(cell), 1, item["id"])
