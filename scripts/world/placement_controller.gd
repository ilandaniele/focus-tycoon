class_name PlacementController
extends Node

signal changed(active: bool, valid: bool)

enum Mode { NONE, PLACE, ADOPT, DRAW }

const VALID_TINT := Color(0.45, 1.0, 0.55, 0.7)
const INVALID_TINT := Color(1.0, 0.4, 0.35, 0.7)
const GRID_TINT := Color(1, 1, 1, 0.35)
const MARKER_LIFT := Vector2(0, -56)
const CARRIED_SIDE := 120.0

var mode := Mode.NONE
var item_id := ""
var cell := Vector2i.ZERO
var size := Vector2i.ONE
var valid := false
var painted := false
var flipped := false
var adopt_targets: Array[String] = []

var _ground: TileMapLayer
var _ghost: Sprite2D
var _marker: Sprite2D
var _overlay: Node2D
var _paint_step := Vector2i.RIGHT
var _last_painted := Vector2i.ZERO


func setup(ground: TileMapLayer, ghost: Sprite2D, overlay: Node2D) -> void:
	_ground = ground
	_ghost = ghost
	_overlay = overlay
	_ghost.centered = false
	_marker = Sprite2D.new()
	_marker.position = MARKER_LIFT
	_ghost.add_child(_marker)
	_overlay.draw.connect(_draw_overlay)


func begin_item(new_item_id: String, new_size: Vector2i, start_cell: Vector2i) -> void:
	mode = Mode.PLACE
	painted = false
	_paint_step = Vector2i.RIGHT
	item_id = new_item_id
	size = new_size
	_marker.visible = true
	adopt_targets.clear()
	_set_flipped(false)
	var texture := ArtRegistry.get_texture(ArtRegistry.item_key(item_id))
	_ghost.texture = texture
	_ghost.offset = -ArtRegistry.object_pivot(texture, IsoGrid.size_of(Config.item(item_id)))
	_scale_ghost(ParkService.starting_scale(item_id))
	_show()
	move_to(start_cell)


func begin_adopt(species_id: String, targets: Array[String]) -> void:
	cancel()
	mode = Mode.ADOPT
	item_id = species_id
	adopt_targets = targets
	_show()
	_ghost.visible = false
	_overlay.queue_redraw()
	changed.emit(true, not targets.is_empty())


func show_carried(texture: Texture2D) -> void:
	_ghost.texture = texture
	_ghost.offset = -texture.get_size() / 2.0
	_ghost.flip_h = false
	_ghost.self_modulate = Color.WHITE
	_ghost.scale = Vector2.ONE * CARRIED_SIDE / maxf(texture.get_width(), texture.get_height())
	_ghost.visible = true
	_marker.visible = false


func carry_to(world_pos: Vector2) -> void:
	_ghost.position = world_pos


func hide_carried() -> void:
	_ghost.visible = false


func begin_draw(new_item_id: String) -> void:
	cancel()
	mode = Mode.DRAW
	item_id = new_item_id
	_show()
	_ghost.visible = false
	_overlay.queue_redraw()
	changed.emit(true, true)


func move_to(new_cell: Vector2i) -> void:
	cell = new_cell
	valid = GameState.park.can_place(size, cell, item_id)
	_ghost.position = IsoGrid.footprint_center(_ground, cell, size)
	_ghost.self_modulate = VALID_TINT if valid else INVALID_TINT
	_marker.texture = ArtRegistry.get_texture("ui/mark_ok" if valid else "ui/mark_bad")
	_overlay.queue_redraw()
	changed.emit(true, valid)


func paint_next() -> void:
	var step := cell - _last_painted
	if painted and ParkModel.STEPS.has(step):
		_paint_step = step
	painted = true
	_last_painted = cell
	var ahead := cell + _paint_step * size
	move_to(ahead if GameState.park.can_place(size, ahead, item_id) else GameState.park.nearest_free_cell(size, cell, item_id))


func can_mirror() -> bool:
	return is_placing() and ParkService.can_mirror(item_id)


func mirror() -> void:
	if can_mirror():
		_set_flipped(not flipped)


func _set_flipped(value: bool) -> void:
	flipped = value
	_ghost.flip_h = value


func cancel() -> void:
	if mode == Mode.NONE:
		return
	mode = Mode.NONE
	painted = false
	valid = false
	adopt_targets.clear()
	_ghost.visible = false
	_overlay.visible = false
	changed.emit(false, false)


func is_placing() -> bool:
	return mode == Mode.PLACE


func hits_ghost(world_pos: Vector2) -> bool:
	return is_placing() and ParkModel.rect_cells(cell, size).has(IsoGrid.cell_at(_ground, world_pos))


func _scale_ghost(factor: float) -> void:
	_ghost.scale = Vector2.ONE * factor
	_marker.scale = Vector2.ONE / factor
	_marker.position = MARKER_LIFT / factor


func _show() -> void:
	_ghost.visible = true
	_overlay.visible = true


func _draw_overlay() -> void:
	var texture := ArtRegistry.get_texture("terrain/grid_ok")
	var park := GameState.park
	for x in park.map_size:
		for y in park.map_size:
			if park.is_cell_unlocked(Vector2i(x, y)):
				_draw_cell(texture, Vector2i(x, y), GRID_TINT)
	if is_placing():
		for footprint_cell in ParkModel.rect_cells(cell, size):
			_draw_cell(texture, footprint_cell, VALID_TINT if valid else INVALID_TINT)
	for enclosure_uid in adopt_targets:
		for footprint_cell in park.cells_of(enclosure_uid):
			_draw_cell(texture, footprint_cell, VALID_TINT)


func _draw_cell(texture: Texture2D, grid_cell: Vector2i, tint: Color) -> void:
	_overlay.draw_texture(texture, _ground.map_to_local(grid_cell) - texture.get_size() / 2.0, tint)
