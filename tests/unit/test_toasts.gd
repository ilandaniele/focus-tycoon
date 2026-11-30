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


func _assert_inside_host(rect: Rect2) -> void:
	assert_true(rect.position.y >= 0.0 and rect.end.y <= HOST_SIZE.y, "toast band off screen: %s" % rect)
	assert_true(rect.size.y > 0.0, "toast band collapsed: %s" % rect)
