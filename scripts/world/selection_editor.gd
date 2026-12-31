class_name SelectionEditor
extends Node

signal started
signal finished(result: Dictionary)

enum Grab { NONE, MOVE, STRETCH, SCULPT, DRAW }

const HANDLE_REACH := 34.0
const BARRIER_REACH := 26.0
const BARRIER_LIFT := Vector2(0, -12)
const SETTLE_SECONDS := 0.16
const NEW_UID := "new"
const DRAGGED_Z := 1

var uid := ""
var part := EnclosureParts.WHOLE

var _layer: TileMapLayer
var _marker: SelectionMarker
var _camera: Camera2D
var _entities: Node2D
var _refresh_ground: Callable
var _draft_view: EnclosureView
var _views: Dictionary
var _actors: Dictionary
var _grab := Grab.NONE
var _press := Vector2.ZERO
var _run: Dictionary = {}
var _grabbed_cell := Vector2i.ZERO
var _entry: Dictionary = {}
var _draft: Dictionary = {}
var _cells: Array[Vector2i] = []
var _error := ""
var _carried := Vector2.ZERO
var _guests: Array[String] = []
var _drawn_item := ""


func setup(layer: TileMapLayer, marker: SelectionMarker, camera: Camera2D, entities: Node2D, refresh_ground: Callable) -> void:
	_layer = layer
	_marker = marker
	_camera = camera
	_entities = entities
	_refresh_ground = refresh_ground


func track(views: Dictionary, actors: Dictionary) -> void:
	_views = views
	_actors = actors


func select(new_uid: String, new_part: String) -> void:
	uid = new_uid
	part = new_part
	_entry = GameState.park.objects[uid].duplicate(true)
	_draft = {}
	_error = ""
	_highlight(part)
	_mark(_entry, "")


func clear() -> void:
	cancel()
	_highlight(EnclosureParts.WHOLE)
	uid = ""
	_drawn_item = ""
	_marker.clear()


func begin_draw(item_id: String) -> void:
	clear()
	_drawn_item = item_id


func is_drawing() -> bool:
	return _drawn_item != ""


func grab(world_pos: Vector2) -> bool:
	_press = world_pos
	_carried = Vector2.ZERO
	_draft = {}
	_error = ""
	_grab = _pick_grab(world_pos)
	_guests.clear()
	if _grab == Grab.MOVE and part == EnclosureParts.WHOLE:
		_guests = GameState.park.guests_in(uid)
	return _grab != Grab.NONE


func drag(world_pos: Vector2) -> void:
	match _grab:
		Grab.MOVE:
			_drag_move(world_pos)
		Grab.STRETCH, Grab.SCULPT:
			_drag_shape(world_pos)
		Grab.DRAW:
			_drag_drawing(world_pos)


func release() -> void:
	var was := _grab
	_grab = Grab.NONE
	if _draft.is_empty():
		return
	_drop_draft_view()
	var result := _commit(was)
	if not result["ok"]:
		_restore()
	if was == Grab.MOVE and part == EnclosureParts.WHOLE:
		_land(_draft["cell"] if result["ok"] else _entry["cell"])
	_draft = {}
	_error = ""
	finished.emit(result)


func cancel() -> void:
	var was := _grab
	_grab = Grab.NONE
	if _draft.is_empty():
		return
	_drop_draft_view()
	_restore()
	if was == Grab.MOVE and part == EnclosureParts.WHOLE:
		_land(_entry["cell"])
	_draft = {}
	_error = ""
	finished.emit({"ok": false, "error": ""})


func _highlight(id: String) -> void:
	if _views.get(uid) is EnclosureView:
		_views[uid].highlight(id)


func _pick_grab(at: Vector2) -> Grab:
	if is_drawing():
		_grabbed_cell = IsoGrid.cell_at(_layer, at)
		return Grab.DRAW if GameState.park.can_place(Vector2i.ONE, _grabbed_cell, _drawn_item) else Grab.NONE
	if uid == "" or not GameState.park.objects.has(uid):
		return Grab.NONE
	if part != EnclosureParts.WHOLE:
		return Grab.MOVE if _hits_part(at) else Grab.NONE
	if _views.get(uid) is EnclosureView:
		var barrier := _pick_barrier(at)
		if barrier != Grab.NONE:
			return barrier
	return Grab.MOVE if _hits_object(at) else Grab.NONE


func _hits_part(at: Vector2) -> bool:
	return _views[uid].part_at(at).get("part", "") == part or at.distance_to(EnclosureView.spot(_layer, _entry, part)) < HANDLE_REACH / _camera.zoom.x


func _hits_object(at: Vector2) -> bool:
	var cell := IsoGrid.cell_at(_layer, at)
	if uid in [GameState.park.object_at(cell), GameState.park.yard_at(cell)]:
		return true
	return _views.has(uid) and _views[uid] is PlacedObject and _views[uid].hits(at)


func _pick_barrier(at: Vector2) -> Grab:
	_cells = GameState.park.cells_of(uid)
	var zoom := maxf(_camera.zoom.x, 0.75)
	for run in EnclosureShape.runs(_cells):
		if at.distance_to(SelectionMarker.handle_at(_layer, run)) < HANDLE_REACH / zoom:
			_run = run
			_grabbed_cell = run["cells"][0]
			return Grab.STRETCH
	var nearest := BARRIER_REACH / zoom
	for run in EnclosureShape.runs(_cells):
		for cell: Vector2i in run["cells"]:
			var gap := _gap_to_side(at - BARRIER_LIFT, cell, run["side"])
			if gap < nearest:
				nearest = gap
				_run = run
				_grabbed_cell = cell
	return Grab.SCULPT if nearest < BARRIER_REACH / zoom else Grab.NONE


func _gap_to_side(at: Vector2, cell: Vector2i, side: Vector2i) -> float:
	var flat := Vector2(1, 2)
	var middle := _layer.map_to_local(cell) + IsoGrid.half_step(side)
	var half := IsoGrid.half_step(Vector2i(side.y, side.x))
	var closest := Geometry2D.get_closest_point_to_segment(at * flat, (middle - half) * flat, (middle + half) * flat)
	return closest.distance_to(at * flat)


func _drag_move(at: Vector2) -> void:
	var delta := at - _press
	var step := Vector2i(IsoGrid.cells_between(delta).round())
	var draft := _entry.duplicate(true)
	if part == EnclosureParts.WHOLE:
		draft["cell"] += step
		_error = "" if GameState.park.can_move(uid, draft["cell"]) else "invalid_cell"
	else:
		var spot := Vector2i(EnclosureParts.offset(Config.item(_entry["item_id"]), _entry, part)) + step
		draft.get_or_add("parts", {})[part] = spot
		_error = "" if ParkService.can_move_part(uid, part, _entry["cell"] + spot) else "invalid_cell"
	if _draft.is_empty() and step == Vector2i.ZERO:
		return
	_show(draft)
	_carry(delta - _carried)


func _carry(offset: Vector2) -> void:
	_carried += offset
	if not _views.has(uid):
		return
	if part != EnclosureParts.WHOLE:
		_views[uid].nudge(part, offset)
		return
	for view: Node2D in _carried_views():
		view.position += offset
		view.z_index = DRAGGED_Z
	for actor in _residents():
		actor.carry(offset)
		actor.z_index = DRAGGED_Z


func _carried_views() -> Array:
	return ([uid] + _guests).map(func(carried: String) -> Node2D: return _views[carried])


func _residents() -> Array:
	return GameState.park.animals_in(uid).map(func(animal: Dictionary) -> AnimalActor: return _actors[animal["uid"]])


func _drag_shape(at: Vector2) -> void:
	var step := Vector2i(IsoGrid.cells_between(at - _press).round())
	var side: Vector2i = _run["side"]
	var wanted: Array[Vector2i]
	if _grab == Grab.STRETCH:
		wanted = EnclosureShape.stretched(_cells, _run, step.x * side.x + step.y * side.y)
	elif step == Vector2i.ZERO:
		wanted = _cells
	else:
		wanted = EnclosureShape.sculpted(_cells, _grabbed_cell, side, _grabbed_cell + step)
	if wanted.is_empty() or (_draft.is_empty() and wanted.size() == _cells.size()):
		return
	var open := GameState.park.open_cells(wanted, _entry["item_id"], uid)
	_show_shape(_entry, open if open.size() < _cells.size() else EnclosureShape.joined(open, _cells[0]))


func _drag_drawing(at: Vector2) -> void:
	var open := GameState.park.open_cells(EnclosureShape.box(_grabbed_cell, IsoGrid.cell_at(_layer, at)), _drawn_item)
	var blank := ParkService.blank_entry(NEW_UID, _drawn_item, _grabbed_cell)
	_show_shape(blank, EnclosureShape.joined(open, _grabbed_cell))


func _show_shape(entry: Dictionary, cells: Array[Vector2i]) -> void:
	_error = ParkService.shape_error(entry["item_id"], "" if is_drawing() else uid, cells)
	_show(EnclosureShape.entry_for(Config.item(entry["item_id"]), entry, cells, GameState.park.guest_cells(cells)))


func _show(draft: Dictionary) -> void:
	if draft == _draft:
		return
	var is_first := _draft.is_empty()
	_draft = draft
	if is_first:
		started.emit()
	_stage(is_first)
	_mark(draft, _price_text())


func _stage(is_first: bool) -> void:
	var park := GameState.park
	var view: Node2D = _views.get(uid)
	if _grab == Grab.MOVE and part == EnclosureParts.WHOLE and view != null:
		if is_first:
			_refresh_ground.call(park.preview_with(uid, {}))
			if view is EnclosureView:
				view.lift(_layer)
		return
	_refresh_ground.call(park.preview_with(_draft["uid"], _draft))
	if _grab == Grab.MOVE:
		return
	if is_drawing():
		if _draft_view == null:
			_draft_view = EnclosureView.new()
			_entities.add_child(_draft_view)
			_draft_view.setup(_layer, _draft)
		view = _draft_view
	view.show_entry(_layer, _draft, true)


func _drop_draft_view() -> void:
	if _draft_view != null:
		_draft_view.queue_free()
		_draft_view = null


func _price_text() -> String:
	if _grab == Grab.MOVE:
		return ""
	if _error != "" and _error != "insufficient_funds":
		return UIKit.t("error." + _error)
	var count := ParkModel.entry_cells(_draft, _draft["cell"]).size()
	var size_text := UIKit.fmt("shape.size", [count])
	var refund := 0 if is_drawing() else ParkService.shape_refund(uid, count)
	if refund > 0:
		return size_text + " · " + UIKit.fmt("shape.refund", [refund])
	var cost := ParkService.shape_cost(_draft["item_id"], "" if is_drawing() else uid, count)
	var price := UIKit.fmt("shape.price", [int(cost["coins"])])
	if int(cost["nature"]) > 0:
		price += " + " + UIKit.fmt("shape.nature", [int(cost["nature"])])
	return size_text + " · " + price


func _mark(entry: Dictionary, text: String) -> void:
	var is_enclosure: bool = Config.item(entry["item_id"])["category"] == "enclosure"
	if part != EnclosureParts.WHOLE and not is_drawing():
		_marker.show_spot(EnclosureView.spot(_layer, entry, part), _error == "")
		return
	var cells := ParkModel.entry_cells(entry, entry["cell"])
	var runs: Array[Dictionary] = []
	if is_enclosure:
		runs = EnclosureShape.runs(cells)
	_marker.show_cells(_layer, cells, runs, _error == "", text)


func _commit(was: Grab) -> Dictionary:
	if _error != "":
		return {"ok": false, "error": _error}
	var cells := ParkModel.entry_cells(_draft, _draft["cell"])
	match was:
		Grab.DRAW:
			return ParkService.buy_shape(_drawn_item, cells)
		Grab.STRETCH, Grab.SCULPT:
			return ParkService.reshape(uid, cells)
	var moved := false
	if part == EnclosureParts.WHOLE:
		moved = ParkService.move_object(uid, _draft["cell"], GameState.park.is_flipped(uid))
	else:
		moved = ParkService.move_part(uid, part, _entry["cell"] + _draft["parts"][part])
	return {"ok": moved, "error": "" if moved else "invalid_cell", "uid": uid}


func _restore() -> void:
	_error = ""
	_refresh_ground.call(GameState.park)
	if not GameState.park.objects.has(uid):
		_marker.clear()
		return
	if _views.has(uid):
		_views[uid].place(_layer, _entry["cell"])
	for guest in _guests:
		_views[guest].place(_layer, GameState.park.objects[guest]["cell"])
	_mark(_entry, "")


## Everything is already drawn in its cell: glide there from where the finger left it.
func _land(cell: Vector2i) -> void:
	if not _views.has(uid):
		return
	var left: Vector2 = IsoGrid.offset_of(cell - _entry["cell"]) - _carried
	for view: Node2D in _carried_views():
		var home := view.position
		view.z_index = 0
		view.position = home - left
		view.create_tween().tween_property(view, "position", home, SETTLE_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	for actor: AnimalActor in _residents():
		actor.z_index = 0
		actor.carry(left)
