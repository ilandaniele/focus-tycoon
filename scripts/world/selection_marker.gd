class_name SelectionMarker
extends Node2D

const LINE_WIDTH := 5.0
const HALO_WIDTH := 10.0
const FILL := Color(1.0, 0.78, 0.25, 0.2)
const ARROW := Vector2(17, 20)
const ARROW_RISE := 8.0
const ARROW_SECONDS := 0.55

var _edges: PackedVector2Array = []
var _tiles: Array[PackedVector2Array] = []
var _arrow := Node2D.new()
var _bob: Tween


func _ready() -> void:
	z_index = 2
	visible = false
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)


func show_cells(layer: TileMapLayer, cells: Array[Vector2i], top: Vector2) -> void:
	var centers: Array[Vector2] = []
	for cell in cells:
		centers.append(layer.map_to_local(cell))
	_show(centers, top)


func show_spot(center: Vector2, top: Vector2) -> void:
	_show([center], top)


func clear() -> void:
	visible = false
	if _bob != null:
		_bob.kill()


func _show(centers: Array[Vector2], top: Vector2) -> void:
	clear()
	_edges.clear()
	_tiles.clear()
	var half := Vector2(IsoGrid.TILE) / 2.0
	var corners: Array[Vector2] = [Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0)]
	for center in centers:
		var tile: PackedVector2Array = []
		for index in corners.size():
			var from := corners[index]
			var to := corners[(index + 1) % corners.size()]
			tile.append(center + from)
			if not centers.has(center + from + to):
				_edges.append_array([center + from, center + to])
		_tiles.append(tile)
	visible = true
	queue_redraw()
	_arrow.position = top
	if not UIKit.reduce_motion():
		_bob = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_bob.tween_property(_arrow, "position:y", top.y - ARROW_RISE, ARROW_SECONDS)
		_bob.tween_property(_arrow, "position:y", top.y, ARROW_SECONDS)


func _draw() -> void:
	for tile in _tiles:
		draw_colored_polygon(tile, FILL)
	if _edges.is_empty():
		return
	draw_multiline(_edges, ThemeFactory.CREAM, HALO_WIDTH)
	draw_multiline(_edges, ThemeFactory.SUN, LINE_WIDTH)


func _draw_arrow() -> void:
	var points: PackedVector2Array = [Vector2(-ARROW.x, -ARROW.y), Vector2(ARROW.x, -ARROW.y), Vector2.ZERO]
	_arrow.draw_colored_polygon(points, ThemeFactory.SUN)
	points.append(points[0])
	_arrow.draw_polyline(points, ThemeFactory.CREAM, LINE_WIDTH, true)
