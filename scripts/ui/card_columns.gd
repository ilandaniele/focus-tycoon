class_name CardColumns
extends Container

## Stacks cards, and deals them into two columns when the window is wide.
const GAP := 16.0


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


static func column_count(width: float) -> int:
	return 2 if SideMargins.is_wide(width) else 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_place()


func _get_minimum_size() -> Vector2:
	var widest := 0.0
	for card in _cards():
		widest = maxf(widest, card.get_combined_minimum_size().x)
	return Vector2(widest, _heights().max())


func _place() -> void:
	var width := _column_width()
	var heights := PackedFloat32Array()
	heights.resize(column_count(size.x))
	for card in _cards():
		var column := _shortest(heights)
		var tall := card.get_combined_minimum_size().y
		fit_child_in_rect(card, Rect2(column * (width + GAP), heights[column], width, tall))
		heights[column] += tall + GAP
	update_minimum_size()


func _heights() -> Array:
	var heights := PackedFloat32Array()
	heights.resize(column_count(size.x))
	for card in _cards():
		heights[_shortest(heights)] += card.get_combined_minimum_size().y + GAP
	return Array(heights).map(func(height: float) -> float: return maxf(0.0, height - GAP))


func _shortest(heights: PackedFloat32Array) -> int:
	var found := 0
	for index in heights.size():
		if heights[index] < heights[found]:
			found = index
	return found


func _column_width() -> float:
	var count := column_count(size.x)
	return (size.x - GAP * (count - 1)) / count


func _cards() -> Array[Control]:
	var cards: Array[Control] = []
	for child: Node in get_children():
		if child is Control and child.visible and not child.top_level:
			cards.append(child)
	return cards
