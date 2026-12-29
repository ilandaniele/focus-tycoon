class_name EnclosureParts
extends RefCounted

const WHOLE := ""
const BORDER := "border"
const SIGN := "sign"
const DECOR := "decor"
const DETAIL := "detail"


static func ids(item: Dictionary, kind: String) -> Array[String]:
	var found: Array[String] = []
	var key := "details" if kind == DETAIL else kind
	for index in item.get(key, []).size():
		found.append("%s:%d" % [kind, index])
	return found


static func kind_of(part: String) -> String:
	return part.get_slice(":", 0)


static func is_movable(part: String) -> bool:
	return kind_of(part) in [DECOR, DETAIL, SIGN]


static func art_key(item: Dictionary, part: String) -> String:
	var index := part.get_slice(":", 1).to_int()
	match kind_of(part):
		DECOR:
			return "objects/" + str(item["decor"][index])
		DETAIL:
			return item["details"][index][0]
	return "objects/enclosure_sign"


## Position in cells from the corner of the enclosure. Details may start between two cells.
static func offset(item: Dictionary, entry: Dictionary, part: String) -> Vector2:
	var moved: Dictionary = entry.get("parts", {})
	if moved.has(part) and (part != SIGN or _is_front(entry, moved[part])):
		return Vector2(moved[part])
	var index := part.get_slice(":", 1).to_int()
	match kind_of(part):
		DECOR:
			return Vector2(_corners(entry["size"])[index])
		DETAIL:
			var detail: Array = item["details"][index]
			return Vector2(float(detail[1]), float(detail[2]))
	return Vector2(_default_sign(entry))


static func decor_cells(item: Dictionary, entry: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part in ids(item, DECOR):
		cells.append(entry["cell"] + Vector2i(offset(item, entry, part)))
	return cells


static func can_move(item: Dictionary, entry: Dictionary, part: String, to: Vector2i) -> bool:
	if not is_movable(part) or not _offsets(entry).has(to):
		return false
	if part == SIGN:
		return _is_front(entry, to)
	if kind_of(part) == DETAIL:
		return true
	return ids(item, DECOR).all(func(other: String) -> bool: return other == part or Vector2i(offset(item, entry, other)) != to)


static func _offsets(entry: Dictionary) -> Array:
	var cells: Array = entry["extra"].duplicate()
	for x: int in entry["size"].x:
		for y: int in entry["size"].y:
			cells.append(Vector2i(x, y))
	return cells


static func _is_front(entry: Dictionary, cell: Vector2i) -> bool:
	var cells := _offsets(entry)
	return cells.has(cell) and not cells.has(cell + Vector2i.DOWN)


static func _default_sign(entry: Dictionary) -> Vector2i:
	@warning_ignore("integer_division")
	var cell := Vector2i(entry["size"].x / 2, entry["size"].y - 1)
	while not _is_front(entry, cell):
		cell += Vector2i.DOWN
	return cell


static func _corners(size: Vector2i) -> Array[Vector2i]:
	return [Vector2i.ZERO, Vector2i(size.x - 1, 0), Vector2i(0, size.y - 1), size - Vector2i.ONE]
