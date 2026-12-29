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
const MIN_DETAIL_REACH := Vector2(30, 18)

var uid := ""
var size := Vector2i.ONE
var _item_id := ""
var _parts: Dictionary = {}


static func details(layer: TileMapLayer, entry: Dictionary) -> Array[Dictionary]:
	var item := Config.item(entry["item_id"])
	var found: Array[Dictionary] = []
	for part in EnclosureParts.ids(item, EnclosureParts.DETAIL):
		found.append({"key": EnclosureParts.art_key(item, part), "at": spot(layer, entry, part), "tint": Color.WHITE})
	return found


static func spot(layer: TileMapLayer, entry: Dictionary, part: String) -> Vector2:
	var cells := EnclosureParts.offset(Config.item(entry["item_id"]), entry, part)
	var at := layer.map_to_local(entry["cell"]) + 2.0 * (EDGE_X * cells.x + EDGE_Y * cells.y)
	return at + EDGE_Y if part == EnclosureParts.SIGN else at


static func has_barrier(item: Dictionary) -> bool:
	return GameState.settings["park_style"] == "zoo" or not item.has("wild_edge")


func setup(layer: TileMapLayer, entry: Dictionary) -> void:
	uid = entry["uid"]
	_item_id = entry["item_id"]
	size = entry["size"]
	y_sort_enabled = true
	place(layer, entry["cell"])


func place(layer: TileMapLayer, cell: Vector2i) -> void:
	position = IsoGrid.footprint_center(layer, cell, size)
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_parts.clear()
	var item := Config.item(_item_id)
	var cells := GameState.park.cells_of(uid)
	for covered in cells:
		_add_border(item, covered, cells, layer.map_to_local(covered) - position)
	var entry: Dictionary = GameState.park.objects[uid]
	for part in EnclosureParts.ids(item, EnclosureParts.DECOR):
		_add_piece(part, EnclosureParts.art_key(item, part), spot(layer, entry, part) - position, 0)
	if has_barrier(item):
		_add_sign(spot(layer, entry, EnclosureParts.SIGN) - position)


func highlight(part: String) -> void:
	for id: String in _parts:
		for sprite: Sprite2D in _parts[id]:
			sprite.self_modulate = SELECTED_TINT if id == part else Color.WHITE


func top_of(part: String) -> float:
	var top := 0.0
	for sprite: Sprite2D in _parts.get(part, []):
		top = maxf(top, -(sprite.offset.y + sprite.texture.get_image().get_used_rect().position.y) * sprite.scale.y)
	return top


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
	for part in EnclosureParts.ids(item, EnclosureParts.DETAIL):
		var picture := ArtRegistry.get_texture(EnclosureParts.art_key(item, part)).get_size() / ArtRegistry.ASSET_SCALE
		var reach := (picture * 0.4).max(MIN_DETAIL_REACH)
		if ((world_pos - spot(layer, GameState.park.objects[uid], part)) / reach).length() < 1.0:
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
	var roll := absi(hash([covered - GameState.park.objects[uid]["cell"], side]))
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
	return sprite
