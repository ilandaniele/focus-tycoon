class_name EnclosureView
extends Node2D

const BACK_FENCE_Z := -1
const FRONT_FENCE_Z := 0
const EDGE_X := Vector2(32, 16)
const EDGE_Y := Vector2(-32, 16)
const WILD_SCALE := 0.55
const WILD_GAP := 3
const SIGN_SCALE := 0.85
const BOARD_CENTER := Vector2(0, -32)
const BOARD_SIZE := Vector2(40, 21)
const SELECTED_TINT := Color(1.35, 1.2, 0.8)
const RISE_SECONDS := 0.2
const RISE_FROM := 0.35
const LIFTED_DETAIL_Z := -2
const MIN_DETAIL_REACH := Vector2(30, 18)

var uid := ""
var size := Vector2i.ONE
var _item_id := ""
var _entry: Dictionary = {}
var _standing: Dictionary = {}
var _parts: Dictionary = {}


static func details(layer: TileMapLayer, entry: Dictionary) -> Array[Dictionary]:
	var item := Config.item(entry["item_id"])
	var found: Array[Dictionary] = []
	for part in _flat_details(item):
		found.append({"key": EnclosureParts.art_key(item, part), "at": spot(layer, entry, part), "tint": Color.WHITE})
	return found


static func _flat_details(item: Dictionary) -> Array[String]:
	return EnclosureParts.ids(item, EnclosureParts.DETAIL).filter(func(part: String) -> bool: return not EnclosureParts.stands(item, part))


static func spot(layer: TileMapLayer, entry: Dictionary, part: String) -> Vector2:
	var cells := EnclosureParts.offset(Config.item(entry["item_id"]), entry, part)
	var at := layer.map_to_local(entry["cell"]) + 2.0 * (EDGE_X * cells.x + EDGE_Y * cells.y)
	return at + EDGE_Y if part == EnclosureParts.SIGN else at


static func has_barrier(item: Dictionary) -> bool:
	return GameState.settings["park_style"] == "zoo" or not item.has("wild_edge")


func setup(layer: TileMapLayer, entry: Dictionary) -> void:
	uid = entry["uid"]
	_item_id = entry["item_id"]
	y_sort_enabled = true
	show_entry(layer, entry, false)


func place(layer: TileMapLayer, _cell: Vector2i) -> void:
	show_entry(layer, GameState.park.objects[uid], false)


## New stretches of barrier rise from the ground when the outline is being pulled.
func show_entry(layer: TileMapLayer, entry: Dictionary, animated: bool) -> void:
	_entry = entry
	size = entry["size"]
	position = IsoGrid.footprint_center(layer, entry["cell"], size)
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_parts.clear()
	var before := _standing
	_standing = {}
	var item := Config.item(_item_id)
	var cells := ParkModel.entry_cells(entry, entry["cell"])
	for covered in cells:
		_add_border(item, covered, cells, layer.map_to_local(covered) - position)
	for part in EnclosureParts.standing_ids(item):
		_add_piece(part, EnclosureParts.art_key(item, part), spot(layer, entry, part) - position, 0)
	if has_barrier(item):
		_add_sign(spot(layer, entry, EnclosureParts.SIGN) - position)
	if animated and not UIKit.reduce_motion():
		_raise_new(before)


## Takes the pieces painted on the ground along while the enclosure is carried.
func lift(layer: TileMapLayer) -> void:
	for detail in details(layer, _entry):
		_add_piece(EnclosureParts.DETAIL, detail["key"], detail["at"] - position, LIFTED_DETAIL_Z)


func highlight(part: String) -> void:
	for id: String in _parts:
		for sprite: Sprite2D in _parts[id]:
			sprite.self_modulate = SELECTED_TINT if id == part else Color.WHITE


func nudge(part: String, offset: Vector2) -> void:
	for sprite: Sprite2D in _parts.get(part, []):
		sprite.position += offset


func _raise_new(before: Dictionary) -> void:
	for at: Vector2i in _standing:
		if before.has(at):
			continue
		var sprite: Sprite2D = _standing[at]
		var full := sprite.scale
		sprite.scale = full * Vector2(1.0, RISE_FROM)
		sprite.create_tween().tween_property(sprite, "scale", full, RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func part_at(world_pos: Vector2) -> Dictionary:
	var front: Dictionary = {}
	for id: String in _parts:
		for sprite: Sprite2D in _parts[id]:
			if not sprite.is_pixel_opaque(sprite.to_local(world_pos)):
				continue
			var depth := sprite.global_position.y + sprite.z_index * 1000.0
			if front.is_empty() or depth > front["depth"]:
				front = {"part": id, "depth": depth}
	return front


func detail_at(layer: TileMapLayer, world_pos: Vector2) -> String:
	var item := Config.item(_item_id)
	for part in _flat_details(item):
		var picture := ArtRegistry.get_texture(EnclosureParts.art_key(item, part)).get_size() / ArtRegistry.ASSET_SCALE
		var reach := (picture * 0.4).max(MIN_DETAIL_REACH)
		if ((world_pos - spot(layer, _entry, part)) / reach).length() < 1.0:
			return part
	return EnclosureParts.WHOLE


func _add_border(item: Dictionary, covered: Vector2i, cells: Array[Vector2i], at: Vector2) -> void:
	var sides: Array[Array] = [
		[Vector2i.UP, -EDGE_Y, "x", BACK_FENCE_Z], [Vector2i.LEFT, -EDGE_X, "y", BACK_FENCE_Z],
		[Vector2i.DOWN, EDGE_Y, "x", FRONT_FENCE_Z], [Vector2i.RIGHT, EDGE_X, "y", FRONT_FENCE_Z],
	]
	for side in sides:
		if cells.has(covered + side[0]):
			continue
		if has_barrier(item):
			_add_piece(EnclosureParts.BORDER, "objects/%s_fence_%s" % [_item_id, side[2]], at + side[1], side[3])
		else:
			_add_wild_edge(item["wild_edge"], covered, side[0], at + side[1])


func _add_wild_edge(plants: Array, covered: Vector2i, side: Vector2i, at: Vector2) -> void:
	var roll := absi(hash([covered - _entry["cell"], side]))
	if roll % WILD_GAP == 0:
		return
	var sprite := _add_piece(EnclosureParts.BORDER, "objects/" + str(plants[roll % plants.size()]), at, 0)
	sprite.scale = Vector2.ONE * WILD_SCALE


func _add_sign(at: Vector2) -> void:
	var board := _add_piece(EnclosureParts.SIGN, "objects/enclosure_sign", at, FRONT_FENCE_Z)
	var animals := GameState.park.animals_in(uid)
	var picture := Sprite2D.new()
	picture.texture = ArtRegistry.species_thumbnail(animals[0]["species_id"]) if not animals.is_empty() else ArtRegistry.get_texture("ui/icon_nature")
	picture.position = BOARD_CENTER
	var fit := BOARD_SIZE / picture.texture.get_size()
	picture.scale = Vector2.ONE * minf(fit.x, fit.y)
	board.scale = Vector2.ONE * SIGN_SCALE
	board.add_child(picture)


func _add_piece(part: String, key: String, at: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ArtRegistry.get_texture(key)
	sprite.centered = false
	sprite.offset = -ArtRegistry.object_pivot(sprite.texture, Vector2i.ONE)
	sprite.position = at
	sprite.z_index = z
	add_child(sprite)
	_parts.get_or_add(part, []).append(sprite)
	if part == EnclosureParts.BORDER:
		_standing[Vector2i(position + at)] = sprite
	return sprite
