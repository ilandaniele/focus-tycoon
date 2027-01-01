class_name ParkModel
extends RefCounted

const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SHAPE_STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1),
]
const MAX_ANIMAL_NAME := 20
const ALREADY_GROWN := -1
const STARTER_PREFIX := "s"

var map_size: int
var unlocked_size: int
var objects: Dictionary = {}
var animals: Dictionary = {}
var _occupancy: Dictionary = {}
var _yards: Dictionary = {}


func _init(p_map_size: int, p_unlocked_size: int) -> void:
	map_size = p_map_size
	unlocked_size = p_unlocked_size


func unlocked_rect() -> Rect2i:
	return Rect2i(Vector2i.ONE * _margin(), Vector2i.ONE * unlocked_size)


func is_cell_unlocked(cell: Vector2i) -> bool:
	return unlocked_rect().has_point(cell)


@warning_ignore("integer_division")
func entrance_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(_margin() + unlocked_size, map_size):
		cells.append(Vector2i(map_size / 2, y))
	return cells


@warning_ignore("integer_division")
func gate_cell() -> Vector2i:
	return Vector2i(map_size / 2, _margin() + unlocked_size - 1)


@warning_ignore("integer_division")
func grow(new_size: int) -> void:
	if new_size <= map_size:
		return
	var offset := Vector2i.ONE * ((new_size - map_size) / 2)
	map_size = new_size
	_occupancy.clear()
	_yards.clear()
	for entry: Dictionary in objects.values():
		entry["cell"] += offset
		_occupy(entry["uid"])


func can_place(size: Vector2i, cell: Vector2i, item_id: String = "") -> bool:
	return can_cover(rect_cells(cell, size), item_id)


func can_move(uid: String, cell: Vector2i) -> bool:
	if not objects.has(uid) or not can_cover(entry_cells(objects[uid], cell), objects[uid]["item_id"], uid):
		return false
	var carried := guests_in(uid)
	var step: Vector2i = cell - objects[uid]["cell"]
	return carried.all(func(guest: String) -> bool:
		return cells_of(guest).all(func(covered: Vector2i) -> bool:
			var occupant: String = _occupancy.get(covered + step, "")
			return occupant == "" or carried.has(occupant)))


## Plants and ornaments standing completely inside an enclosure. They travel with it.
func guests_in(uid: String) -> Array[String]:
	var found: Array[String] = []
	if ParkLayer.of(objects[uid]["item_id"]) != ParkLayer.Layer.YARD:
		return found
	for covered in cells_of(uid):
		var guest: String = _occupancy.get(covered, "")
		if guest != "" and not found.has(guest) and cells_of(guest).all(func(cell: Vector2i) -> bool: return yard_at(cell) == uid):
			found.append(guest)
	return found


## Cells of an outline already taken by plants and ornaments.
func guest_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	return cells.filter(func(cell: Vector2i) -> bool: return _occupancy.has(cell))


func cells_of(uid: String) -> Array[Vector2i]:
	return entry_cells(objects[uid], objects[uid]["cell"])


func open_cells(cells: Array[Vector2i], item_id: String, ignore_uid: String = "") -> Array[Vector2i]:
	return cells.filter(func(cell: Vector2i) -> bool: return can_cover([cell], item_id, ignore_uid))


## A copy to draw while something is being dragged. An empty entry leaves the object out.
func preview_with(uid: String, entry: Dictionary) -> ParkModel:
	var preview := ParkModel.new(map_size, unlocked_size)
	preview.objects = objects.duplicate()
	preview.objects.erase(uid)
	if not entry.is_empty():
		preview.objects[uid] = entry
	for placed: String in preview.objects:
		preview._occupy(placed)
	return preview


func set_shape(uid: String, entry: Dictionary) -> void:
	if objects.has(uid):
		_release(uid)
	objects[uid] = entry
	_occupy(uid)


func is_flipped(uid: String) -> bool:
	return objects.has(uid) and objects[uid].get("flipped", false)


func set_flipped(uid: String, flipped: bool) -> void:
	if flipped:
		objects[uid]["flipped"] = true
	else:
		objects[uid].erase("flipped")


func move_part(uid: String, part: String, cell: Vector2i) -> void:
	objects[uid].get_or_add("parts", {})[part] = cell - objects[uid]["cell"]


func can_cover(cells: Array[Vector2i], item_id: String = "", ignore_uid: String = "") -> bool:
	var layer := ParkLayer.of(item_id)
	for covered in cells:
		if not is_cell_unlocked(covered):
			return false
		for occupant: String in [_occupancy.get(covered, ""), _yards.get(covered, "")]:
			if occupant != "" and occupant != ignore_uid and not ParkLayer.can_share(layer, ParkLayer.of(objects[occupant]["item_id"])):
				return false
	return true


func nearest_free_cell(size: Vector2i, start: Vector2i, item_id: String = "") -> Vector2i:
	for radius in map_size:
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var candidate := start + Vector2i(dx, dy)
				if can_place(size, candidate, item_id):
					return candidate
	return start


func place(uid: String, item_id: String, size: Vector2i, cell: Vector2i) -> bool:
	if objects.has(uid) or not can_place(size, cell, item_id):
		return false
	objects[uid] = {"uid": uid, "item_id": item_id, "cell": cell, "size": size, "extra": []}
	_occupy(uid)
	return true


func move(uid: String, cell: Vector2i) -> bool:
	if not can_move(uid, cell):
		return false
	var step: Vector2i = cell - objects[uid]["cell"]
	var moving: Array[String] = guests_in(uid)
	moving.append(uid)
	for moved in moving:
		_release(moved)
	for moved in moving:
		objects[moved]["cell"] += step
		_occupy(moved)
	return true


func remove(uid: String) -> Dictionary:
	if not objects.has(uid) or not animals_in(uid).is_empty():
		return {}
	var entry: Dictionary = objects[uid]
	_release(uid)
	objects.erase(uid)
	return entry


## What stands on a cell: the plant before the enclosure around it.
func object_at(cell: Vector2i) -> String:
	return _occupancy.get(cell, yard_at(cell))


func yard_at(cell: Vector2i) -> String:
	return _yards.get(cell, "")


func animals_in(enclosure_uid: String) -> Array:
	return animals.values().filter(func(animal: Dictionary) -> bool: return animal["enclosure_uid"] == enclosure_uid)


func add_animal(uid: String, species_id: String, enclosure_uid: String) -> void:
	animals[uid] = {"uid": uid, "species_id": species_id, "enclosure_uid": enclosure_uid}


static func is_starter(uid: String) -> bool:
	return uid.begins_with(STARTER_PREFIX + "_")


## Objects the player put there, without the ones the park came with.
func own_objects() -> Array:
	return objects.keys().filter(func(uid: String) -> bool: return not is_starter(uid))


func level_of(uid: String) -> int:
	return int(objects[uid].get("level", 1))


func set_level(uid: String, level: int) -> void:
	objects[uid]["level"] = level


func set_start_xp(uid: String, xp: int) -> void:
	_living(uid)["start_xp"] = xp


func start_xp(uid: String) -> int:
	return int(_living(uid).get("start_xp", ALREADY_GROWN))


func animal_name(uid: String) -> String:
	return animals.get(uid, {}).get("name", "")


func rename_animal(uid: String, new_name: String) -> bool:
	if not animals.has(uid):
		return false
	var clean := new_name.strip_edges().left(MAX_ANIMAL_NAME)
	if clean == "":
		animals[uid].erase("name")
	else:
		animals[uid]["name"] = clean
	return true


func to_dict() -> Dictionary:
	var saved_objects: Dictionary = {}
	for uid: String in objects:
		var entry: Dictionary = objects[uid]
		var cell: Vector2i = entry["cell"]
		var size: Vector2i = entry["size"]
		saved_objects[uid] = {"uid": uid, "item_id": entry["item_id"], "cell": [cell.x, cell.y], "size": [size.x, size.y]}
		if entry.has("start_xp"):
			saved_objects[uid]["start_xp"] = entry["start_xp"]
		if entry.has("level"):
			saved_objects[uid]["level"] = entry["level"]
		if is_flipped(uid):
			saved_objects[uid]["flipped"] = true
		if not entry["extra"].is_empty():
			saved_objects[uid]["extra"] = entry["extra"].map(func(offset: Vector2i) -> Array: return [offset.x, offset.y])
		for part: String in entry.get("parts", {}):
			var offset: Vector2i = entry["parts"][part]
			saved_objects[uid].get_or_add("parts", {})[part] = [offset.x, offset.y]
	return {"map_size": map_size, "unlocked_size": unlocked_size, "objects": saved_objects, "animals": animals.duplicate(true)}


static func from_dict(d: Dictionary) -> ParkModel:
	var park := ParkModel.new(int(d["map_size"]), int(d["unlocked_size"]))
	var saved_objects: Dictionary = d.get("objects", {})
	for uid: String in saved_objects:
		var entry: Dictionary = saved_objects[uid]
		var saved_cell: Array = entry["cell"]
		var saved_size: Array = entry["size"]
		var size := Vector2i(int(saved_size[0]), int(saved_size[1]))
		var cell := Vector2i(int(saved_cell[0]), int(saved_cell[1]))
		var extra: Array = entry.get("extra", []).map(func(offset: Array) -> Vector2i: return Vector2i(int(offset[0]), int(offset[1])))
		park.objects[uid] = {"uid": uid, "item_id": entry["item_id"], "cell": cell, "size": size, "extra": extra}
		if entry.has("start_xp"):
			park.set_start_xp(uid, int(entry["start_xp"]))
		if entry.has("level"):
			park.set_level(uid, int(entry["level"]))
		park.set_flipped(uid, entry.get("flipped", false))
		for part: String in entry.get("parts", {}):
			var offset: Array = entry["parts"][part]
			park.move_part(uid, part, cell + Vector2i(int(offset[0]), int(offset[1])))
		park._occupy(uid)
	park.animals = d.get("animals", {}).duplicate(true)
	return park


func _living(uid: String) -> Dictionary:
	return animals[uid] if animals.has(uid) else objects[uid]


@warning_ignore("integer_division")
func _margin() -> int:
	return (map_size - unlocked_size) / 2


static func rect_cells(cell: Vector2i, size: Vector2i) -> Array[Vector2i]:
	return EnclosureShape.box(cell, cell + size - Vector2i.ONE)


static func entry_cells(entry: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	var cells := rect_cells(cell, entry["size"])
	for offset: Vector2i in entry["extra"]:
		cells.append(cell + offset)
	return cells


func _occupy(uid: String) -> void:
	var cells_by_layer := _cells_by_layer(uid)
	for covered in cells_of(uid):
		cells_by_layer[covered] = uid


func _release(uid: String) -> void:
	var cells_by_layer := _cells_by_layer(uid)
	for covered in cells_of(uid):
		cells_by_layer.erase(covered)


func _cells_by_layer(uid: String) -> Dictionary:
	return _yards if ParkLayer.of(objects[uid]["item_id"]) == ParkLayer.Layer.YARD else _occupancy
