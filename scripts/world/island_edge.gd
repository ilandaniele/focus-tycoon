class_name IslandEdge
extends Node2D

const CLIFF_DEPTH := 64.0
const CLIFF_TEXTURE_WIDTH := 256.0
const SHALLOWS_MARGINS: Array[float] = [132.0, 84.0, 34.0]
const SHALLOWS: Array[Color] = [Color("94D2DF"), Color("A9DCE3"), Color("D8F1EE")]
const LEFT_LIGHT := Color("FFF4E2")
const RIGHT_LIGHT := Color("C9B7AE")

var _bounds := Rect2()
var _cliff: Texture2D


func setup(layer: TileMapLayer, map_size: int) -> void:
	_bounds = IsoGrid.map_rect(layer, map_size)
	_cliff = GroundView.texture("cliff")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	queue_redraw()


func _draw() -> void:
	var corners := IsoGrid.diamond(_bounds)
	for index in SHALLOWS.size():
		draw_colored_polygon(_shore(corners, SHALLOWS_MARGINS[index]), SHALLOWS[index])
	_draw_face(corners[3], corners[2], LEFT_LIGHT)
	_draw_face(corners[2], corners[1], RIGHT_LIGHT)


func _shore(corners: PackedVector2Array, margin: float) -> PackedVector2Array:
	var down := Vector2(0, CLIFF_DEPTH)
	return PackedVector2Array([
		corners[0] - Vector2(0, margin / 2.0),
		corners[1] + Vector2(margin, 0),
		corners[1] + down + Vector2(margin, 0),
		corners[2] + down + Vector2(0, margin / 2.0),
		corners[3] + down - Vector2(margin, 0),
		corners[3] - Vector2(margin, 0),
	])


func _draw_face(from: Vector2, to: Vector2, light: Color) -> void:
	var down := Vector2(0, CLIFF_DEPTH)
	var span := absf(to.x - from.x) / CLIFF_TEXTURE_WIDTH
	var depth := CLIFF_DEPTH / CLIFF_TEXTURE_WIDTH
	draw_polygon(
		PackedVector2Array([from, to, to + down, from + down]),
		PackedColorArray([light]),
		PackedVector2Array([Vector2.ZERO, Vector2(span, 0), Vector2(span, depth), Vector2(0, depth)]),
		_cliff,
	)
