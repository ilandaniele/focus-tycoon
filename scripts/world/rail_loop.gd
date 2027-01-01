class_name RailLoop
extends Node2D

const STATION := "train_station"
const GAP_TO_PARK := 2
const CELLS_PER_SECOND := 1.5
const CARRIAGE_GAP := 0.84
const CARRIAGES: Array[String] = ["scenery/train", "scenery/wagon_teal", "scenery/wagon_gold"]

var _stops: Array[Vector2] = []
var _cells: Array[Vector2i] = []
var _carriages: Array[Sprite2D] = []
var _travelled := 0.0


static func cells(park: ParkModel) -> Array[Vector2i]:
	var has_station := park.objects.values().any(func(entry: Dictionary) -> bool: return entry["item_id"] == STATION)
	if not has_station:
		return []
	return RailRoute.loop(park.unlocked_rect().grow(GAP_TO_PARK))


func refresh(entities: Node2D, layer: TileMapLayer, park: ParkModel) -> void:
	for node: Node in get_children() + _carriages.filter(is_instance_valid):
		node.queue_free()
	_carriages.clear()
	_cells = cells(park)
	_stops.assign(_cells.map(layer.map_to_local))
	set_process(not _cells.is_empty())
	if _cells.is_empty():
		return
	for index in _cells.size():
		_lay(index)
	for key in CARRIAGES:
		var carriage := Sprite2D.new()
		carriage.centered = false
		carriage.set_meta("art", key)
		entities.add_child(carriage)
		_carriages.append(carriage)
	_run(0.0)


func _process(delta: float) -> void:
	if not UIKit.reduce_motion():
		_run(delta * CELLS_PER_SECOND)


func _lay(index: int) -> void:
	var to_previous := _cells[index - 1] - _cells[index]
	var corner := RailRoute.corner(to_previous, _cells[(index + 1) % _cells.size()] - _cells[index])
	var rail := Sprite2D.new()
	rail.centered = false
	_dress(rail, "scenery/rail" if corner < 0 else "scenery/rail_corner_%d" % corner)
	rail.flip_h = corner < 0 and to_previous.x == 0
	rail.position = _stops[index]
	add_child(rail)


func _dress(sprite: Sprite2D, key: String) -> void:
	sprite.texture = ArtRegistry.get_texture(key)
	sprite.offset = -ArtRegistry.object_pivot(sprite.texture, Vector2i.ONE)


func _run(step: float) -> void:
	_travelled = fposmod(_travelled + step, _cells.size())
	for index in _carriages.size():
		if is_instance_valid(_carriages[index]):
			_put(_carriages[index], fposmod(_travelled - index * CARRIAGE_GAP, _cells.size()))


func _put(carriage: Sprite2D, at: float) -> void:
	var here := int(at) % _cells.size()
	var along := at - floorf(at)
	var next := (here + 1) % _cells.size()
	var entry := (_stops[here - 1] + _stops[here]) / 2.0
	var exit := (_stops[here] + _stops[next]) / 2.0
	carriage.position = entry.lerp(_stops[here], along).lerp(_stops[here].lerp(exit, along), along)
	var heading := _cells[here] - _cells[here - 1] if along < 0.5 else _cells[next] - _cells[here]
	var key: String = carriage.get_meta("art")
	if key == CARRIAGES[0]:
		key += "_front" if heading.x + heading.y > 0 else "_back"
	_dress(carriage, key)
	carriage.flip_h = heading.x == 0
