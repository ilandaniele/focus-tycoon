class_name RailRoute
extends RefCounted

const CORNERS := {
	[Vector2i.LEFT, Vector2i.UP]: 0,
	[Vector2i.RIGHT, Vector2i.UP]: 1,
	[Vector2i.RIGHT, Vector2i.DOWN]: 2,
	[Vector2i.LEFT, Vector2i.DOWN]: 3,
}


## Cells of the border of a rectangle, in the order a train visits them.
static func loop(area: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var last := area.end - Vector2i.ONE
	for x in range(area.position.x, last.x):
		cells.append(Vector2i(x, area.position.y))
	for y in range(area.position.y, last.y):
		cells.append(Vector2i(last.x, y))
	for x in range(last.x, area.position.x, -1):
		cells.append(Vector2i(x, last.y))
	for y in range(last.y, area.position.y, -1):
		cells.append(Vector2i(area.position.x, y))
	return cells


## Number of the curved piece that joins both neighbours, or -1 on a straight.
static func corner(to_previous: Vector2i, to_next: Vector2i) -> int:
	return CORNERS.get([to_previous, to_next], CORNERS.get([to_next, to_previous], -1))
