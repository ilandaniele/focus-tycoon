class_name SessionGuardBackend
extends RefCounted


func is_supported() -> bool:
	return false


func has_permission() -> bool:
	return false


func request_permission() -> void:
	pass


func watch(_plan: Dictionary) -> void:
	pass


func stop() -> void:
	pass


## Unix time when the person started to use something else, or 0.
func left_at() -> int:
	return 0


func clear_left() -> void:
	pass
