class_name SideMargins
extends MarginContainer

const PHONE_WIDTH := 720.0
const WIDE_FROM := 960.0

var _max_width: float
var _left: float
var _right: float


static func is_wide(width: float) -> bool:
	return width >= WIDE_FROM


static func extra(width: float, max_width: float) -> float:
	return maxf((width - max_width) / 2.0, 0.0)


static func pin_to_bottom(panel: Control, bottom: float) -> void:
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -bottom
	var side := extra(panel.get_parent_area_size().x, PHONE_WIDTH)
	panel.offset_left += side
	panel.offset_right -= side


static func pin_to_top(panel: Control, top: float) -> void:
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	panel.offset_top = top
	var side := extra(panel.get_parent_area_size().x, PHONE_WIDTH)
	panel.offset_left += side
	panel.offset_right -= side


func _init(max_width: float, left: float, right: float) -> void:
	_max_width = max_width
	_left = left
	_right = right
	resized.connect(_center)
	_center()


func _center() -> void:
	var side := extra(get_parent_area_size().x if is_inside_tree() else size.x, _max_width)
	add_theme_constant_override("margin_left", roundi(_left + side))
	add_theme_constant_override("margin_right", roundi(_right + side))
