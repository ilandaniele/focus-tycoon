extends TestCase

const HOST_SIZE := Vector2(720, 1600)

var _host: Control
var _toasts: Toasts


func before_each() -> void:
	_host = Control.new()
	_host.size = HOST_SIZE
	(Engine.get_main_loop() as SceneTree).root.add_child(_host)
	_toasts = Toasts.new()
	_host.add_child(_toasts)


func after_each() -> void:
	_host.free()


func test_toasts_band_sits_inside_screen_without_insets() -> void:
	_assert_inside_host(_toasts.get_rect())


func test_toasts_band_moves_up_by_bottom_safe_area() -> void:
	var resting := _toasts.get_rect()
	_toasts.inset({"left": 0.0, "top": 106.0, "right": 0.0, "bottom": 61.0})
	var inset := _toasts.get_rect()
	_assert_inside_host(inset)
	assert_eq(inset.end.y, resting.end.y - 61.0)
	assert_eq(inset.size, resting.size)


func test_the_same_message_is_not_stacked_twice() -> void:
	_toasts.push("No")
	_toasts.push("No")
	assert_eq(_toasts.get_child_count(), 1)
	_toasts.push("Yes")
	assert_eq(_toasts.get_child_count(), 2)


func test_a_short_message_stays_small_and_moves_to_the_corner_on_wide_screens() -> void:
	_toasts.push("No")
	var panel: Control = _toasts.get_child(0)
	assert_eq(panel.size_flags_horizontal, Control.SIZE_SHRINK_CENTER)
	assert_true(panel.get_combined_minimum_size().x < HOST_SIZE.x / 2.0)
	_host.size = Vector2(2000, 1200)
	assert_eq(panel.size_flags_horizontal, Control.SIZE_SHRINK_END)


func _assert_inside_host(rect: Rect2) -> void:
	assert_true(rect.position.y >= 0.0 and rect.end.y <= HOST_SIZE.y, "toast band off screen: %s" % rect)
	assert_true(rect.size.y > 0.0, "toast band collapsed: %s" % rect)
