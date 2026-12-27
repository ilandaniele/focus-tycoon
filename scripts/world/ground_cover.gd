class_name GroundCover
extends Node2D

const GAP := 4
const DETAIL_KEYS: Array[String] = ["cover/water_hole", "cover/ice_hole"]

static var _atlas: Texture2D
static var _regions: Dictionary = {}

var _pieces: Array[Dictionary] = []


func refresh(layer: TileMapLayer, park: ParkModel, map: GroundMap) -> void:
	_pieces.clear()
	for x in park.map_size:
		for y in park.map_size:
			var cell := Vector2i(x, y)
			if map.paths.has(cell) or park.object_at(cell) != "":
				continue
			for piece in Scenery.cover_pieces(cell, park.is_cell_unlocked(cell), _borders_path(map, cell)):
				piece["at"] = layer.map_to_local(cell) + piece["offset"]
				_pieces.append(piece)
	for entry: Dictionary in park.objects.values():
		_pieces.append_array(EnclosureView.details(layer, entry))
	_pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)
	queue_redraw()


func _draw() -> void:
	if _atlas == null:
		_build_atlas()
	for piece in _pieces:
		var region: Rect2 = _regions[piece["key"]]
		var size := region.size / ArtRegistry.ASSET_SCALE
		var pivot := Vector2(size.x / 2.0, size.y - IsoGrid.TILE.y / 2.0)
		draw_texture_rect_region(_atlas, Rect2(piece["at"] - pivot, size), region, piece["tint"])


static func _borders_path(map: GroundMap, cell: Vector2i) -> bool:
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(side: Vector2i) -> bool: return map.paths.has(cell + side))


static func _build_atlas() -> void:
	var images: Dictionary = {}
	var width := 0
	var height := 0
	for key in Scenery.cover_keys() + DETAIL_KEYS:
		var image := ArtRegistry.get_texture(key).get_image()
		image.convert(Image.FORMAT_RGBA8)
		images[key] = image
		width += image.get_width() + GAP
		height = maxi(height, image.get_height())
	var sheet := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var x := 0
	for key: String in images:
		var image: Image = images[key]
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(x, 0))
		_regions[key] = Rect2(Vector2(x, 0), image.get_size())
		x += image.get_width() + GAP
	_atlas = ImageTexture.create_from_image(sheet)
