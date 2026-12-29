class_name ParkWorld
extends Node2D

signal object_tapped(uid: String, part: String)
signal animal_tapped(uid: String, actor: AnimalActor)
signal placement_changed(active: bool, valid: bool)
signal tap_resolved(result: Dictionary)

const MARKER_LIFT := 46.0
const MARKER_GAP := 10.0
const REPEATABLE: Array[String] = ["path", "plant"]
const ANIMAL_SCENE := preload("res://scenes/world/animal_actor.tscn")

var _objects: Dictionary = {}
var _actors: Dictionary = {}
var _shown_scales: Dictionary = {}
var _crowd := VisitorCrowd.new()
var _marker := SelectionMarker.new()

@onready var _island_edge: IslandEdge = $IslandEdge
@onready var _ground: TileMapLayer = $Ground
@onready var _ground_view: GroundView = $GroundView
@onready var _beds: TileMapLayer = $Beds
@onready var _cover: GroundCover = $GroundCover
@onready var _grid_overlay: Node2D = $GridOverlay
@onready var _entities: Node2D = $Entities
@onready var _wild_props: WildProps = $Entities/WildProps
@onready var _ghost: Sprite2D = $Ghost
@onready var _placement: PlacementController = $PlacementController
@onready var _camera: CameraController = $Camera2D


func _ready() -> void:
	_ground.tile_set = IsoGrid.tile_set()
	_beds.tile_set = BedTiles.build()
	_beds.scale = Vector2.ONE / ArtRegistry.ASSET_SCALE
	_placement.setup(_ground, _ghost, _grid_overlay)
	_placement.changed.connect(placement_changed.emit)
	add_child(_marker)
	_camera.tapped.connect(_on_tapped)
	_camera.dragged.connect(_on_dragged)
	_camera.drag_filter = _placement.hits_ghost
	GameState.state_loaded.connect(rebuild)
	ParkService.object_placed.connect(_on_object_placed)
	ParkService.object_moved.connect(_on_object_moved)
	ParkService.object_removed.connect(_on_object_removed)
	ParkService.object_resized.connect(_on_object_resized)
	ParkService.animal_adopted.connect(_on_animal_adopted)
	GameState.settings_changed.connect(_on_setting_changed)
	Economy.resources_changed.connect(_on_resources_changed)
	ParkService.park_expanded.connect(_on_park_expanded)
	rebuild()


func set_active(active: bool) -> void:
	if not active:
		cancel_placement()
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


func begin_placement(item_id: String) -> void:
	var size := IsoGrid.size_of(Config.item(item_id))
	var start := GameState.park.nearest_free_cell(size, IsoGrid.origin_for(IsoGrid.cell_at(_ground, _camera.position), size))
	_placement.begin_item(PlacementController.Mode.PLACE, item_id, size, "", start)


func begin_move(uid: String) -> void:
	var entry: Dictionary = GameState.park.objects[uid]
	_placement.begin_item(PlacementController.Mode.MOVE, entry["item_id"], entry["size"], uid, entry["cell"])


func begin_shape(uid: String) -> void:
	_placement.begin_shape(uid)


func begin_move_part(uid: String, part: String) -> void:
	_placement.begin_part(uid, part)


func select(uid: String, part: String = EnclosureParts.WHOLE) -> void:
	var entry: Dictionary = GameState.park.objects[uid]
	var view: Node2D = _objects.get(uid)
	if EnclosureParts.is_movable(part):
		var at := EnclosureView.spot(_ground, entry, part)
		_marker.show_spot(at, at - Vector2(0, view.top_of(part) + MARKER_GAP))
	else:
		var center := IsoGrid.footprint_center(_ground, entry["cell"], entry["size"])
		_marker.show_cells(_ground, GameState.park.cells_of(uid), center - Vector2(0, _marker_height(view)))
	if view is EnclosureView:
		view.highlight(part)


func deselect() -> void:
	_marker.clear()
	for view: Node2D in _objects.values():
		if view is EnclosureView:
			view.highlight(EnclosureParts.WHOLE)


func _marker_height(view: Node2D) -> float:
	return view.height() * view.scale.y + MARKER_GAP if view is PlacedObject else MARKER_LIFT


func placement_hint() -> String:
	if _placement.mode == PlacementController.Mode.ADOPT:
		return UIKit.t("build.adopt_hint")
	if _placement.mode == PlacementController.Mode.PART:
		return UIKit.t("part.move_hint")
	if not is_shaping():
		return ""
	return UIKit.fmt("build.shape_hint", [int(ParkService.cell_cost_of(_placement.uid).get("coins", 0))])


func is_shaping() -> bool:
	return _placement.mode == PlacementController.Mode.SHAPE


func can_mirror_placement() -> bool:
	return _placement.can_mirror()


func mirror_placement() -> void:
	_placement.mirror()


func placement_cancel_key() -> String:
	return "build.done" if _placement.painted else "ui.cancel"


func placement_confirm_key() -> String:
	return "build.adopt" if _placement.mode == PlacementController.Mode.ADOPT else "build.confirm"


func begin_adopt_target(species_id: String) -> void:
	var targets: Array[String] = []
	targets.assign(ParkService.enclosures_for(species_id))
	_placement.begin_adopt(species_id, targets)


func confirm_placement() -> Dictionary:
	if _placement.mode == PlacementController.Mode.ADOPT and not _placement.adopt_targets.is_empty():
		return _adopt_into(_placement.adopt_targets[0])
	if not _placement.is_placing():
		return {"ok": false, "error": "invalid_cell"}
	var result := _commit_placement()
	if result["ok"]:
		_continue_or_finish()
	return result


func _continue_or_finish() -> void:
	var item := Config.item(_placement.item_id)
	if _placement.mode == PlacementController.Mode.PLACE and _can_repeat(item):
		_placement.paint_next()
	else:
		_placement.cancel()


func _can_repeat(item: Dictionary) -> bool:
	var paintable: bool = REPEATABLE.has(item["category"]) or item.has("joins")
	return paintable and GameState.progress["tutorial_done"] and GameState.ledger.can_afford(item["cost"])


func cancel_placement() -> void:
	_placement.cancel()


func focus_cell(cell: Vector2i) -> void:
	_camera.focus_to(_ground.map_to_local(cell))


func rebuild() -> void:
	var park := GameState.park
	_marker.clear()
	for node: Node in _entities.get_children():
		if node != _wild_props:
			node.queue_free()
	_objects.clear()
	_actors.clear()
	_shown_scales.clear()
	_crowd.forget()
	_paint_ground()
	_refresh_ground()
	for uid: String in park.objects:
		if not ArtRegistry.is_path(park.objects[uid]["item_id"]):
			_spawn_object(uid)
	_refresh_joins()
	for uid: String in park.animals:
		_spawn_animal(uid)
	_refresh_visitors()
	_camera.bounds = IsoGrid.map_rect(_ground, park.map_size)
	_camera.position = _ground.map_to_local(Vector2i(park.map_size, park.map_size) / 2)


func _commit_placement() -> Dictionary:
	if _placement.mode == PlacementController.Mode.MOVE:
		var moved := ParkService.move_object(_placement.uid, _placement.cell, _placement.flipped)
		return {"ok": moved, "error": "" if moved else "invalid_cell", "uid": _placement.uid}
	if _placement.mode == PlacementController.Mode.PART:
		var placed := ParkService.move_part(_placement.uid, _placement.part, _placement.cell)
		return {"ok": placed, "error": "" if placed else "invalid_cell", "uid": _placement.uid}
	return ParkService.buy_and_place(_placement.item_id, _placement.cell, _placement.flipped)


func _paint_ground() -> void:
	_wild_props.paint(_ground, GameState.park)
	_island_edge.setup(_ground, GameState.park.map_size)


func _refresh_ground() -> void:
	var park := GameState.park
	var map := GroundMap.new(park)
	_ground_view.refresh(_ground, park, map)
	_cover.refresh(_ground, park, map)
	_beds.clear()
	var beds := CellJoin.groups(park, Config.catalog, "bed")
	for cell: Vector2i in beds:
		BedTiles.paint(_beds, cell, BedTiles.bed_key(beds[cell], CellJoin.mask(cell, beds)))


func _refresh_joins() -> void:
	var groups := CellJoin.groups(GameState.park, Config.catalog, "joins")
	for uid: String in _objects:
		var entry: Dictionary = GameState.park.objects[uid]
		if groups.has(entry["cell"]):
			_objects[uid].show_art(ArtRegistry.joined_key(entry["item_id"], CellJoin.mask(entry["cell"], groups)))


func _refresh_ground_cover() -> void:
	_refresh_ground()
	_refresh_joins()


func _spawn_object(uid: String) -> void:
	var entry: Dictionary = GameState.park.objects[uid]
	var node: Node2D = EnclosureView.new() if _is_enclosure(entry) else PlacedObject.new()
	_entities.add_child(node)
	node.setup(_ground, entry)
	_objects[uid] = node
	_show_growth(uid, node)


func _is_enclosure(entry: Dictionary) -> bool:
	return Config.item(entry["item_id"])["category"] == "enclosure"


func _spawn_animal(uid: String) -> void:
	var entry: Dictionary = GameState.park.animals[uid]
	var actor: AnimalActor = ANIMAL_SCENE.instantiate()
	_entities.add_child(actor)
	actor.setup(entry["species_id"], entry["enclosure_uid"], _enclosure_points(entry["enclosure_uid"]))
	actor.set_points(_points_for(actor))
	_actors[uid] = actor
	_show_growth(uid, actor)


func _show_growth(uid: String, node: Node2D) -> bool:
	var factor := ParkService.growth_scale(uid)
	if _shown_scales.get(uid, 0.0) == factor:
		return false
	_shown_scales[uid] = factor
	node.scale = Vector2.ONE * factor
	return true


func _refresh_growth(nodes: Dictionary) -> bool:
	var grew := false
	for uid: String in nodes:
		if _show_growth(uid, nodes[uid]):
			WorldFx.pop(nodes[uid])
			grew = true
	return grew


func _refresh_visitors() -> void:
	_crowd.refresh(_entities, _ground, GameState.park)


func _enclosure_points(enclosure_uid: String) -> Array[Vector2]:
	var enclosure: Dictionary = GameState.park.objects[enclosure_uid]
	var decor := EnclosureParts.decor_cells(Config.item(enclosure["item_id"]), enclosure)
	var points: Array[Vector2] = []
	for covered in GameState.park.cells_of(enclosure_uid):
		if not decor.has(covered):
			points.append(_ground.map_to_local(covered))
	return points


func _points_for(actor: AnimalActor) -> Array[Vector2]:
	var points := _enclosure_points(actor.enclosure_uid)
	if GameState.settings["park_style"] == "forest" and actor.can_roam():
		points.append_array(_open_points())
	return points


func _open_points() -> Array[Vector2]:
	var park := GameState.park
	var points: Array[Vector2] = []
	for x in park.map_size:
		for y in park.map_size:
			var cell := Vector2i(x, y)
			if park.is_cell_unlocked(cell) and park.object_at(cell) == "":
				points.append(_ground.map_to_local(cell))
	return points


func _on_object_placed(uid: String) -> void:
	_refresh_all_points()
	_refresh_visitors()
	_refresh_ground_cover()
	var entry: Dictionary = GameState.park.objects[uid]
	if ArtRegistry.is_path(entry["item_id"]):
		WorldFx.celebrate(_entities, _ground.map_to_local(entry["cell"]))
		return
	_spawn_object(uid)
	_refresh_joins()
	WorldFx.celebrate(_entities, _objects[uid].position, _objects[uid])


func _on_animal_adopted(uid: String) -> void:
	_refresh_visitors()
	_spawn_animal(uid)
	var home: String = GameState.park.animals[uid]["enclosure_uid"]
	_objects[home].place(_ground, GameState.park.objects[home]["cell"])
	WorldFx.celebrate(_entities, _actors[uid].position, _actors[uid])


func _on_object_moved(uid: String) -> void:
	_refresh_visitors()
	_refresh_ground_cover()
	if not _objects.has(uid):
		return
	_objects[uid].place(_ground, GameState.park.objects[uid]["cell"])
	if _objects[uid] is PlacedObject:
		_objects[uid].flip_h = GameState.park.is_flipped(uid)
	_refresh_all_points()


func _on_object_resized(uid: String) -> void:
	_refresh_ground()
	_objects[uid].place(_ground, GameState.park.objects[uid]["cell"])
	_refresh_all_points()


func _refresh_all_points() -> void:
	for actor: AnimalActor in _actors.values():
		actor.set_points(_points_for(actor))


func _on_setting_changed(key: String) -> void:
	if key == "park_style":
		rebuild()


func _on_object_removed(uid: String) -> void:
	_refresh_visitors()
	if _objects.has(uid):
		_objects[uid].queue_free()
		_objects.erase(uid)
		_shown_scales.erase(uid)
	_refresh_ground_cover()
	_refresh_all_points()


func _on_resources_changed(_balances: Dictionary) -> void:
	var plants_grew := _refresh_growth(_objects)
	var animals_grew := _refresh_growth(_actors)
	if visible and (plants_grew or animals_grew):
		AudioService.play_sfx("pop")


func _on_park_expanded(_size: int) -> void:
	_paint_ground()
	_refresh_ground()
	_refresh_visitors()
	_refresh_all_points()
	_grid_overlay.queue_redraw()


func _on_tapped(world_pos: Vector2) -> void:
	var cell := IsoGrid.cell_at(_ground, world_pos)
	match _placement.mode:
		PlacementController.Mode.NONE:
			_tap_object(world_pos, cell)
		PlacementController.Mode.ADOPT:
			_tap_adopt_target(cell)
		PlacementController.Mode.SHAPE:
			_tap_shape(cell)
		_:
			_move_ghost_to(cell)


func _on_dragged(world_pos: Vector2) -> void:
	_move_ghost_to(IsoGrid.cell_at(_ground, world_pos))


func _move_ghost_to(cell: Vector2i) -> void:
	_placement.move_to(IsoGrid.origin_for(cell, _placement.size))


func _tap_object(world_pos: Vector2, cell: Vector2i) -> void:
	var animal_uid := _animal_hit(world_pos)
	if animal_uid != "":
		_greet(animal_uid)
		return
	var hit := _sprite_hit(world_pos)
	if hit.is_empty():
		hit = _ground_hit(world_pos, GameState.park.object_at(cell))
	if not hit.is_empty():
		object_tapped.emit(hit["uid"], hit["part"])


func _greet(animal_uid: String) -> void:
	var actor: AnimalActor = _actors[animal_uid]
	actor.greet()
	WorldFx.heart(actor, actor.tag_height())
	animal_tapped.emit(animal_uid, actor)


func _animal_hit(world_pos: Vector2) -> String:
	var front := ""
	for uid: String in _actors:
		if _actors[uid].hits(world_pos) and (front == "" or _actors[uid].position.y > _actors[front].position.y):
			front = uid
	return front


func _sprite_hit(world_pos: Vector2) -> Dictionary:
	var front: Dictionary = {}
	for uid: String in _objects:
		var hit := _object_hit(_objects[uid], world_pos)
		if not hit.is_empty() and (front.is_empty() or hit["depth"] > front["depth"]):
			front = hit.merged({"uid": uid})
	return front


func _object_hit(node: Node2D, world_pos: Vector2) -> Dictionary:
	if node is EnclosureView:
		return node.part_at(world_pos)
	return {"part": EnclosureParts.WHOLE, "depth": node.position.y} if node.hits(world_pos) else {}


func _ground_hit(world_pos: Vector2, uid: String) -> Dictionary:
	if uid == "":
		return {}
	var view: Node2D = _objects.get(uid)
	return {"uid": uid, "part": view.detail_at(_ground, world_pos) if view is EnclosureView else EnclosureParts.WHOLE}


func _tap_adopt_target(cell: Vector2i) -> void:
	var uid := GameState.park.object_at(cell)
	if _placement.adopt_targets.has(uid):
		tap_resolved.emit(_adopt_into(uid))


func _tap_shape(cell: Vector2i) -> void:
	var uid := _placement.uid
	if not GameState.park.touches_shape(uid, cell):
		cancel_placement()
		return
	var owned := GameState.park.object_at(cell) == uid
	var result := ParkService.remove_enclosure_cell(uid, cell) if owned else ParkService.add_enclosure_cell(uid, cell)
	if result["ok"]:
		_placement.refresh()
	tap_resolved.emit(result)


func _adopt_into(enclosure_uid: String) -> Dictionary:
	var result := ParkService.adopt(_placement.item_id, enclosure_uid)
	if result["ok"]:
		_placement.cancel()
	return result
