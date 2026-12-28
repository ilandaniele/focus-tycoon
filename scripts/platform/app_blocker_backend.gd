class_name AppBlockerBackend
extends RefCounted

signal selection_changed(count: int)
signal permissions_changed


func is_supported() -> bool:
	return false


func has_permissions() -> bool:
	return false


func request_permissions() -> void:
	pass


func selected_count() -> int:
	return 0


func pick_apps(_texts: Dictionary) -> void:
	pass


func set_mode(_mode: String) -> void:
	pass


func start_blocking(_windows: Array, _texts: Dictionary) -> void:
	pass


func stop_blocking() -> void:
	pass


func set_daily_limit(_minutes: int, _texts: Dictionary) -> void:
	pass


func set_reminder(_minutes: int, _texts: Dictionary) -> void:
	pass


func used_minutes_today() -> int:
	return 0


func show_usage_report(_texts: Dictionary) -> void:
	pass
