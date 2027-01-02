extends TestCase

const SCREEN_POINT := Vector2(120, 90)

var _camera: CameraController


func before_each() -> void:
	GameState.reset_for_tests("user://test_camera/", FakeClock.new())
	_camera = CameraController.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_camera)


func after_each() -> void:
	_camera.free()


func _world_under(screen_pos: Vector2) -> Vector2:
	return _camera.position + (screen_pos - _camera.get_viewport_rect().size / 2.0) / _camera.zoom


func _flick() -> void:
	_camera._pointer_pressed(0, Vector2(300, 300))
	for step in 5:
		OS.delay_msec(4)
		_camera._on_pointer_moved(0, Vector2(280 - step * 20, 300), Vector2(-20, 0))


func test_zoom_keeps_the_land_under_the_pointer_still() -> void:
	var before := _world_under(SCREEN_POINT)
	for target: float in [1.6, 0.7]:
		_camera._zoom_at(SCREEN_POINT, target)
		assert_near(_camera.zoom.x, target, 0.001)
		assert_near(_world_under(SCREEN_POINT).distance_to(before), 0.0, 0.01)


func test_a_flick_keeps_gliding_and_comes_to_rest() -> void:
	_flick()
	_camera._pointer_released(0, Vector2(200, 300))
	var released_at := _camera.position.x
	_camera._process(0.016)
	assert_true(_camera.position.x > released_at)
	for frame in 300:
		_camera._process(0.016)
	var rest := _camera.position
	_camera._process(0.016)
	assert_eq(_camera.position, rest)


func test_a_touch_stops_the_glide() -> void:
	_flick()
	_camera._pointer_released(0, Vector2(200, 300))
	_camera._pointer_pressed(0, Vector2(200, 300))
	_camera._pointer_released(0, Vector2(200, 300))
	var rest := _camera.position
	_camera._process(0.016)
	assert_eq(_camera.position, rest)


func test_reduced_motion_does_not_glide() -> void:
	GameState.set_setting("reduce_motion", true)
	_flick()
	_camera._pointer_released(0, Vector2(200, 300))
	var rest := _camera.position
	_camera._process(0.016)
	assert_eq(_camera.position, rest)
