class_name SelectionMarker
extends Node2D

const LINE_WIDTH := 5.0
const HALO_WIDTH := 10.0
const FILL_ALPHA := 0.2
const HANDLE_RADIUS := 13.0
const HANDLE_LIFT := Vector2(0, -6)
const TEXT_RISE := 54.0
const TEXT_MARGIN := 12.0
const TEXT_SIZE := 24
const WRONG := Color("E0533D")

var _edges: PackedVector2Array = []
var _tiles: Array[PackedVector2Array] = []
var _handles: Array[Vector2] = []
var _color := ThemeFactory.SUN
var _tag := PanelContainer.new()
var _text := Label.new()


static func handle_at(layer: TileMapLayer, run: Dictionary) -> Vector2:
	var cells: Array = run["cells"]
	var middle := (layer.map_to_local(cells[0]) + layer.map_to_local(cells[-1])) / 2.0
	return middle + IsoGrid.half_step(run["side"]) + HANDLE_LIFT


func _ready() -> void:
	z_index = 2
	visible = false
	_tag.theme = ThemeFactory.build()
	_tag.theme_type_variation = "CardPanel"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("font_size", TEXT_SIZE)
	_tag.add_child(_text)
	add_child(_tag)


func show_cells(layer: TileMapLayer, cells: Array[Vector2i], runs: Array[Dictionary], valid: bool, text: String) -> void:
	var centers: Array[Vector2] = []
	for cell in cells:
		centers.append(layer.map_to_local(cell))
	_handles.clear()
	for run in runs:
		_handles.append(handle_at(layer, run))
	_show(centers, valid, text)


func show_spot(center: Vector2, valid: bool) -> void:
	_handles.clear()
	_show([center], valid, "")


func clear() -> void:
	visible = false


func _show(centers: Array[Vector2], valid: bool, text: String) -> void:
	_color = ThemeFactory.SUN if valid else WRONG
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
	_place_text(centers, text)
	queue_redraw()


func _place_text(centers: Array[Vector2], text: String) -> void:
	_tag.visible = text != ""
	if text == "":
		return
	_text.text = text
	_tag.reset_size()
	var top := centers[0]
	for center in centers:
		top = center if center.y < top.y else top
	_tag.position = top - Vector2(_tag.size.x / 2.0, _tag.size.y + TEXT_RISE)
	var seen := get_canvas_transform().affine_inverse() * get_viewport_rect()
	_tag.position.x = clampf(_tag.position.x, seen.position.x + TEXT_MARGIN, seen.end.x - _tag.size.x - TEXT_MARGIN)


func _draw() -> void:
	for tile in _tiles:
		draw_colored_polygon(tile, Color(_color, FILL_ALPHA))
	if _edges.is_empty():
		return
	draw_multiline(_edges, ThemeFactory.CREAM, HALO_WIDTH)
	draw_multiline(_edges, _color, LINE_WIDTH)
	for handle in _handles:
		draw_circle(handle, HANDLE_RADIUS + 3.0, ThemeFactory.INK, true, -1.0, true)
		draw_circle(handle, HANDLE_RADIUS, ThemeFactory.CREAM, true, -1.0, true)
		draw_circle(handle, HANDLE_RADIUS - 5.0, _color, true, -1.0, true)
