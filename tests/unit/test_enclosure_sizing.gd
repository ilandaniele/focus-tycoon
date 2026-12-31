extends TestCase

const MEADOW := {"id": "enclosure_meadow", "size": [3, 3], "cost": {"coins": 200, "nature": 0}, "capacity": 3}
const TUNING := {"cost_ratio": 1.0, "max_cells": 100}


func _park_with_enclosure() -> ParkModel:
	var park := ParkModel.new(24, 12)
	park.place("o_1", "enclosure_meadow", Vector2i(3, 3), Vector2i(8, 8))
	return park


func test_capacity_scales_with_cells() -> void:
	assert_eq(EnclosureSizing.capacity(MEADOW, 9), 3)
	assert_eq(EnclosureSizing.capacity(MEADOW, 12), 4)
	assert_eq(EnclosureSizing.capacity(MEADOW, 36), 12)
	assert_eq(EnclosureSizing.capacity(MEADOW, 6), 2)
	assert_eq(EnclosureSizing.capacity(MEADOW, 1), 1)


func test_cell_cost_and_value() -> void:
	assert_eq(EnclosureSizing.cell_cost(MEADOW, TUNING), {"coins": 23, "nature": 0})
	assert_eq(EnclosureSizing.shape_cost(MEADOW, 9, TUNING)["coins"], 200)
	assert_eq(EnclosureSizing.shape_cost(MEADOW, 16, TUNING)["coins"], 200 + 7 * 23)
	assert_eq(EnclosureSizing.shape_cost(MEADOW, 4, TUNING)["coins"], 200 - 5 * 23)


func _reshape(park: ParkModel, cells: Array[Vector2i]) -> void:
	park.set_shape("o_1", EnclosureShape.entry_for(Config.item("enclosure_meadow"), park.objects["o_1"], cells))


func test_a_new_outline_occupies_its_cells_and_frees_the_old_ones() -> void:
	var park := _park_with_enclosure()
	var cells := park.cells_of("o_1")
	cells.append(Vector2i(11, 8))
	cells.erase(Vector2i(8, 8))
	_reshape(park, cells)
	assert_eq(park.cells_of("o_1").size(), 9)
	assert_eq(park.object_at(Vector2i(11, 8)), "o_1")
	assert_eq(park.object_at(Vector2i(8, 8)), "")


func test_move_carries_extra_cells_and_save_round_trips() -> void:
	var park := _park_with_enclosure()
	_reshape(park, park.cells_of("o_1") + ([Vector2i(11, 8)] as Array[Vector2i]))
	park.place("o_2", "path_dirt", Vector2i.ONE, Vector2i(12, 6))
	assert_false(park.move("o_1", Vector2i(9, 6)))
	assert_true(park.move("o_1", Vector2i(8, 9)))
	assert_eq(park.object_at(Vector2i(11, 9)), "o_1")
	assert_eq(park.object_at(Vector2i(11, 8)), "")
	var restored := ParkModel.from_dict(park.to_dict())
	assert_eq(restored.cells_of("o_1"), park.cells_of("o_1"))
	assert_eq(restored.object_at(Vector2i(11, 9)), "o_1")


func test_a_preview_leaves_the_park_untouched() -> void:
	var park := _park_with_enclosure()
	assert_eq(park.preview_with("o_1", {}).object_at(Vector2i(8, 8)), "")
	assert_eq(park.object_at(Vector2i(8, 8)), "o_1")
