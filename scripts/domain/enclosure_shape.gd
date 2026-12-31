class_name EnclosureShape
extends RefCounted


static func box(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
		for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
			cells.append(Vector2i(x, y))
	return cells


## Every straight stretch of barrier: the side it looks to and its cells in order.
static func runs(cells: Array[Vector2i]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for side in ParkModel.STEPS:
		var along := Vector2i(absi(side.y), absi(side.x))
		for cell in cells:
			if not _is_edge(cells, cell, side) or _is_edge(cells, cell - along, side):
				continue
			var run: Array[Vector2i] = []
			while _is_edge(cells, cell, side):
				run.append(cell)
				cell += along
			found.append({"side": side, "cells": run})
	return found


## Moves a whole straight side in or out.
static func stretched(cells: Array[Vector2i], run: Dictionary, reach: int) -> Array[Vector2i]:
	var result := cells.duplicate()
	for cell: Vector2i in run["cells"]:
		for step in range(1, reach + 1):
			_include(result, cell + run["side"] * step)
		for step in range(0, -reach):
			result.erase(cell - run["side"] * step)
	return result


## Adds a free piece from the grabbed cell, or bites one off when the barrier is pushed inwards.
static func sculpted(cells: Array[Vector2i], grabbed: Vector2i, side: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result := cells.duplicate()
	var reach := (to.x - grabbed.x) * side.x + (to.y - grabbed.y) * side.y
	if reach >= 0:
		for cell in box(grabbed, to):
			_include(result, cell)
	else:
		for cell in box(grabbed, to + side):
			result.erase(cell)
	return result


static func joined(cells: Array[Vector2i], start: Vector2i) -> Array[Vector2i]:
	var reached: Array[Vector2i] = []
	if cells.has(start):
		reached.append(start)
	var index := 0
	while index < reached.size():
		for step in ParkModel.SHAPE_STEPS:
			var next := reached[index] + step
			if cells.has(next) and not reached.has(next):
				reached.append(next)
		index += 1
	return reached


static func is_connected_shape(cells: Array[Vector2i]) -> bool:
	return not cells.is_empty() and joined(cells, cells[0]).size() == cells.size()


## The saved entry for a new outline. Its pieces stay where they were whenever that spot is still inside.
static func entry_for(item: Dictionary, entry: Dictionary, cells: Array[Vector2i], taken: Array[Vector2i] = []) -> Dictionary:
	var shaped := entry.duplicate(true)
	if not _holds_base(cells, entry["cell"], entry["size"]):
		shaped["cell"] = _corner(cells)
		shaped["size"] = EnclosureSizing.base_size(item)
		if not _holds_base(cells, shaped["cell"], shaped["size"]):
			shaped["size"] = Vector2i.ONE
	var base := ParkModel.rect_cells(shaped["cell"], shaped["size"])
	shaped["extra"] = cells.filter(func(cell: Vector2i) -> bool: return not base.has(cell)) \
		.map(func(cell: Vector2i) -> Vector2i: return cell - shaped["cell"])
	EnclosureParts.refit(item, entry, shaped, taken)
	return shaped


static func _is_edge(cells: Array[Vector2i], cell: Vector2i, side: Vector2i) -> bool:
	return cells.has(cell) and not cells.has(cell + side)


static func _include(cells: Array[Vector2i], cell: Vector2i) -> void:
	if not cells.has(cell):
		cells.append(cell)


static func _holds_base(cells: Array[Vector2i], cell: Vector2i, size: Vector2i) -> bool:
	return ParkModel.rect_cells(cell, size).all(func(covered: Vector2i) -> bool: return cells.has(covered))


static func _corner(cells: Array[Vector2i]) -> Vector2i:
	return cells.reduce(func(best: Vector2i, cell: Vector2i) -> Vector2i: return cell if cell.x + cell.y < best.x + best.y else best)
