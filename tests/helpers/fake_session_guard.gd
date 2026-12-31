class_name FakeSessionGuard
extends SessionGuardBackend

var plan: Dictionary = {}
var left: int = 0
var permission := true


func is_supported() -> bool:
	return true


func has_permission() -> bool:
	return permission


func watch(new_plan: Dictionary) -> void:
	plan = new_plan


func stop() -> void:
	plan = {}


func left_at() -> int:
	return left


func clear_left() -> void:
	left = 0
