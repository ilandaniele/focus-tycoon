class_name PlacedObject
extends Sprite2D

var uid := ""
var size := Vector2i.ONE


func setup(layer: TileMapLayer, entry: Dictionary) -> void:
	uid = entry["uid"]
	size = entry["size"]
	centered = false
	show_art(ArtRegistry.item_key(entry["item_id"]))
	flip_h = entry.get("flipped", false)
	place(layer, entry["cell"])


func show_art(key: String) -> void:
	texture = ArtRegistry.get_texture(key)
	offset = -ArtRegistry.object_pivot(texture, size)


func place(layer: TileMapLayer, cell: Vector2i) -> void:
	position = IsoGrid.footprint_center(layer, cell, size)


func height() -> float:
	return -(offset.y + texture.get_image().get_used_rect().position.y)


func hits(world_pos: Vector2) -> bool:
	return is_pixel_opaque(to_local(world_pos))
