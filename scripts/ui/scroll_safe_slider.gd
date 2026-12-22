class_name ScrollSafeSlider
extends HSlider

enum Drag { NONE, UNDECIDED, SLIDE, SCROLL }

const DECIDE_DISTANCE := 12.0

var _drag := Drag.NONE
var _press_position := Vector2.ZERO


func _init() -> void:
	editable = false
	mouse_filter = Control.MOUSE_FILTER_PASS


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_on_press_changed(event)
	elif event is InputEventMouseMotion and _drag != Drag.NONE:
		_on_drag(event.position)


func _on_press_changed(event: InputEventMouseButton) -> void:
	if event.pressed:
		_drag = Drag.UNDECIDED
		_press_position = event.position
		return
	if _drag == Drag.UNDECIDED:
		_set_value_at(event.position.x)
	_drag = Drag.NONE


func _on_drag(pointer: Vector2) -> void:
	if _drag == Drag.UNDECIDED:
		_drag = _decide(pointer - _press_position)
	if _drag == Drag.SLIDE:
		_set_value_at(pointer.x)
		accept_event()


func _decide(moved: Vector2) -> Drag:
	if moved.length() < DECIDE_DISTANCE:
		return Drag.UNDECIDED
	return Drag.SLIDE if absf(moved.x) > absf(moved.y) else Drag.SCROLL


func _set_value_at(x: float) -> void:
	var grabber_width := get_theme_icon("grabber").get_width()
	ratio = clampf((x - grabber_width / 2.0) / (size.x - grabber_width), 0.0, 1.0)
