class_name Toasts
extends VBoxContainer

const LIFETIME_S := 2.6
const ENTER_S := 0.2
const LEAVE_S := 0.15
const ENTER_SCALE := 0.95
const MAX_TEXT_WIDTH := 480.0
const SIDE := 40.0
const ABOVE_NAV := 250.0
const WIDE_BOTTOM := 32.0
const BAND_HEIGHT := 110.0

var _area: Dictionary = SafeArea.ZERO
var _live: Dictionary = {}


func _ready() -> void:
	add_to_group("toasts")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	resized.connect(_place)
	_place()


func inset(area: Dictionary) -> void:
	_area = area
	_place()


func push(text: String) -> void:
	var panel: PanelContainer = _live.get(text)
	if panel == null:
		panel = _panel(text)
		_live[text] = panel
		add_child(panel)
		_enter(panel)
	_schedule_exit(panel, text)


func _place() -> void:
	var bottom := WIDE_BOTTOM if _is_wide() else ABOVE_NAV
	offset_left = SIDE + _area.left
	offset_right = -SIDE - _area.right
	offset_bottom = -bottom - _area.bottom
	offset_top = offset_bottom - BAND_HEIGHT
	for panel: PanelContainer in _live.values():
		panel.size_flags_horizontal = _side()


func _is_wide() -> bool:
	return SideMargins.is_wide(get_parent_area_size().x)


func _side() -> Control.SizeFlags:
	return Control.SIZE_SHRINK_END if _is_wide() else Control.SIZE_SHRINK_CENTER


func _panel(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "ToastPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = _side()
	var message := UIKit.label(text, "ToastLabel")
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(message)
	message.ready.connect(_wrap_long_text.bind(message))
	return panel


func _wrap_long_text(message: Label) -> void:
	if message.get_minimum_size().x > MAX_TEXT_WIDTH:
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.custom_minimum_size.x = MAX_TEXT_WIDTH


func _enter(panel: PanelContainer) -> void:
	panel.modulate.a = 0.0
	var tween := panel.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(panel, "modulate:a", 1.0, ENTER_S)
	if not UIKit.reduce_motion():
		panel.resized.connect(func() -> void: panel.pivot_offset = panel.size)
		tween.tween_property(panel, "scale", Vector2.ONE, ENTER_S).from(Vector2.ONE * ENTER_SCALE)


func _schedule_exit(panel: PanelContainer, text: String) -> void:
	if panel.has_meta("exit"):
		(panel.get_meta("exit") as Tween).kill()
	var tween := panel.create_tween()
	tween.tween_interval(LIFETIME_S)
	tween.tween_callback(func() -> void: _live.erase(text))
	tween.tween_property(panel, "modulate:a", 0.0, LEAVE_S)
	tween.tween_callback(panel.queue_free)
	panel.set_meta("exit", tween)
