extends TestCase

const START := Vector2(300, 20)

var _slider: ScrollSafeSlider


func before_each() -> void:
	_slider = ScrollSafeSlider.new()
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.value = 0.2
	(Engine.get_main_loop() as SceneTree).root.add_child(_slider)
	_slider.size = Vector2(400, 40)


func after_each() -> void:
	_slider.free()


func test_vertical_drag_keeps_value() -> void:
	_press(true, START)
	_move(START + Vector2(3, -60))
	_move(START + Vector2(80, -200))
	_press(false, START + Vector2(80, -200))
	assert_near(_slider.value, 0.2)


func test_horizontal_drag_changes_value() -> void:
	_press(true, START)
	_move(START + Vector2(40, 2))
	_move(Vector2(400, 90))
	_press(false, Vector2(400, 90))
	assert_near(_slider.value, 1.0)


func test_tap_sets_value_at_pointer() -> void:
	_press(true, Vector2(200, 20))
	assert_near(_slider.value, 0.2)
	_press(false, Vector2(200, 20))
	assert_near(_slider.value, 0.5)


func test_motion_without_press_is_ignored() -> void:
	_move(Vector2(400, 20))
	assert_near(_slider.value, 0.2)


func _press(pressed: bool, position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	_slider._gui_input(event)


func _move(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	_slider._gui_input(event)
