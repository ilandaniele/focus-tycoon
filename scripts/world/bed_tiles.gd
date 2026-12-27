class_name BedTiles
extends RefCounted

const SOURCE_ID := 0
const COLUMNS := 8
const GAP := 2
const TILE := IsoGrid.TILE * ArtRegistry.ASSET_SCALE
const BED_TYPES: Array[String] = ["soil", "water", "sand"]
const EDGE_PAINT_ORDER: Array[int] = [1, 3, 0, 2]

static var _coords: Dictionary = {}


static func keys() -> Array[String]:
	var found: Array[String] = []
	for type in BED_TYPES:
		for mask in CellJoin.MASK_COUNT:
			found.append(bed_key(type, mask))
	return found


static func bed_key(type: String, mask: int) -> String:
	return "beds/%s_%d" % [type, mask]


static func build() -> TileSet:
	var tile_keys := keys()
	var step := TILE + Vector2i(GAP, GAP)
	var rows := ceili(tile_keys.size() / float(COLUMNS))
	var atlas := Image.create_empty(step.x * COLUMNS, step.y * rows, false, Image.FORMAT_RGBA8)
	_coords.clear()
	for index in tile_keys.size():
		var at := Vector2i(index % COLUMNS, floori(index / float(COLUMNS)))
		_coords[tile_keys[index]] = at
		atlas.blit_rect(_image(tile_keys[index]), Rect2i(Vector2i.ZERO, TILE), at * step)
	return _tile_set(ImageTexture.create_from_image(atlas))


static func paint(layer: TileMapLayer, cell: Vector2i, key: String) -> void:
	layer.set_cell(cell, SOURCE_ID, _coords[key])


static func _tile_set(atlas: Texture2D) -> TileSet:
	var source := TileSetAtlasSource.new()
	source.texture = atlas
	source.texture_region_size = TILE
	source.separation = Vector2i(GAP, GAP)
	for at: Vector2i in _coords.values():
		source.create_tile(at)
	var tile_set := IsoGrid.tile_set(TILE)
	tile_set.add_source(source, SOURCE_ID)
	return tile_set


static func _image(key: String) -> Image:
	var type := key.get_slice("/", 1).get_slice("_", 0)
	var mask := key.get_slice("_", 1).to_int()
	var image := _rgba("beds/" + type)
	for bit in EDGE_PAINT_ORDER:
		if not mask & (1 << bit):
			image.blend_rect(_rgba("beds/%s_edge_%d" % [type, bit]), Rect2i(Vector2i.ZERO, TILE), Vector2i.ZERO)
	return image


static func _rgba(key: String) -> Image:
	var image: Image = ArtRegistry.get_texture(key).get_image().duplicate()
	image.convert(Image.FORMAT_RGBA8)
	return image
