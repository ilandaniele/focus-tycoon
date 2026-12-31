class_name ItemCarry
extends Node

signal moved(world_pos: Vector2)
signal dropped(world_pos: Vector2)

const FINGER_LIFT := Vector2(0, -70)

var _camera: Camera2D


func setup(camera: Camera2D) -> void:
	_camera = camera
	set_process_input(false)


func start(screen_pos: Vector2) -> void:
	set_process_input(true)
	moved.emit(_to_world(screen_pos))


func stop() -> void:
	set_process_input(false)


func is_active() -> bool:
	return is_processing_input()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		moved.emit(_to_world(event.position + FINGER_LIFT))
	elif event is InputEventScreenTouch and not event.pressed:
		_drop(event.position + FINGER_LIFT)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseMotion:
		moved.emit(_to_world(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop(event.position)


func _drop(screen_pos: Vector2) -> void:
	stop()
	dropped.emit(_to_world(screen_pos))


func _to_world(screen_pos: Vector2) -> Vector2:
	return _camera.get_canvas_transform().affine_inverse() * screen_pos
