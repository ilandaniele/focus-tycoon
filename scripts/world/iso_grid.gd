class_name IsoGrid
extends RefCounted

const TILE := Vector2i(128, 64)


static func tile_set(tile: Vector2i = TILE) -> TileSet:
	var grid := TileSet.new()
	grid.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	grid.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	grid.tile_size = tile
	return grid


static func diamond(bounds: Rect2) -> PackedVector2Array:
	var center := bounds.get_center()
	return PackedVector2Array([
		Vector2(center.x, bounds.position.y),
		Vector2(bounds.end.x, center.y),
		Vector2(center.x, bounds.end.y),
		Vector2(bounds.position.x, center.y),
	])


static func footprint_center(layer: TileMapLayer, cell: Vector2i, size: Vector2i) -> Vector2:
	return (layer.map_to_local(cell) + layer.map_to_local(cell + size - Vector2i.ONE)) / 2.0


static func offset_of(step: Vector2) -> Vector2:
	return Vector2((step.x - step.y) * TILE.x, (step.x + step.y) * TILE.y) / 2.0


static func half_step(side: Vector2i) -> Vector2:
	return offset_of(side) / 2.0


static func cells_between(offset: Vector2) -> Vector2:
	var across := offset / Vector2(TILE)
	return Vector2(across.y + across.x, across.y - across.x)


static func cell_at(layer: TileMapLayer, world_pos: Vector2) -> Vector2i:
	return layer.local_to_map(layer.to_local(world_pos))


static func origin_for(center_cell: Vector2i, size: Vector2i) -> Vector2i:
	return center_cell - (size - Vector2i.ONE) / 2


static func map_rect(layer: TileMapLayer, map_size: int) -> Rect2:
	var last := Vector2i(map_size - 1, map_size - 1)
	var top_left := Vector2(layer.map_to_local(Vector2i(0, last.y)).x, layer.map_to_local(Vector2i.ZERO).y) - Vector2(TILE) / 2.0
	var bottom_right := Vector2(layer.map_to_local(Vector2i(last.x, 0)).x, layer.map_to_local(last).y) + Vector2(TILE) / 2.0
	return Rect2(top_left, bottom_right - top_left)


static func size_of(item: Dictionary) -> Vector2i:
	var size: Variant = item.get("size", Vector2i.ONE)
	if size is Vector2i:
		return size
	return Vector2i(int(size[0]), int(size[1]))
