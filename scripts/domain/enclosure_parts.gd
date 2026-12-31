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


## Pieces that rise from the ground and take up their cell, unlike the ones painted on it.
static func stands(item: Dictionary, part: String) -> bool:
	return kind_of(part) in [DECOR, DETAIL] and art_key(item, part).begins_with("objects/")


static func standing_ids(item: Dictionary) -> Array[String]:
	return (ids(item, DECOR) + ids(item, DETAIL)).filter(func(part: String) -> bool: return stands(item, part))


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


static func standing_cells(item: Dictionary, entry: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part in standing_ids(item):
		cells.append(entry["cell"] + Vector2i(offset(item, entry, part)))
	return cells


static func can_move(item: Dictionary, entry: Dictionary, part: String, to: Vector2i) -> bool:
	if not is_movable(part) or not _offsets(entry).has(to):
		return false
	if part == SIGN:
		return _is_front(entry, to)
	if not stands(item, part):
		return true
	return standing_ids(item).all(func(other: String) -> bool: return other == part or Vector2i(offset(item, entry, other)) != to)


## Keeps every piece on its spot after the outline changed, or gives it a free cell when the spot is gone or a plant took it.
static func refit(item: Dictionary, old: Dictionary, entry: Dictionary, guests: Array[Vector2i]) -> void:
	var shift: Vector2i = old["cell"] - entry["cell"]
	var same_base: bool = shift == Vector2i.ZERO and old["size"] == entry["size"]
	var old_parts: Dictionary = old.get("parts", {})
	var cells := _offsets(entry)
	var parts: Dictionary = {}
	var blocked := guests.map(func(cell: Vector2i) -> Vector2i: return cell - entry["cell"])
	var taken: Array[Vector2i] = []
	for part in ids(item, DECOR) + ids(item, DETAIL):
		var spot := Vector2i(offset(item, old, part)) + shift
		var is_solid := stands(item, part)
		var fits := cells.has(spot) and not blocked.has(spot) and not (is_solid and taken.has(spot))
		if not fits:
			spot = _spare_cell(cells, taken + blocked)
		if is_solid:
			taken.append(spot)
		if not (fits and same_base and not old_parts.has(part)):
			parts[part] = spot
	if old_parts.has(SIGN):
		parts[SIGN] = old_parts[SIGN] + shift
	entry["parts"] = parts


static func _spare_cell(cells: Array, taken: Array) -> Vector2i:
	for cell: Vector2i in cells:
		if not taken.has(cell):
			return cell
	return cells[0]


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
