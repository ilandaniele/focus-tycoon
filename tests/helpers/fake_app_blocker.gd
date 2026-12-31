class_name FakeAppBlocker
extends AppBlockerBackend

var daily_limit: int = -1
var limit_texts: Dictionary = {}
var reminder: int = -1
var reminder_texts: Dictionary = {}
var windows: Array = []
var mode: String = ""
var focus_texts: Dictionary = {}
var apps: int = 2
var granted: bool = true


func is_supported() -> bool:
	return true


func has_permissions() -> bool:
	return granted


func selected_count() -> int:
	return apps


func set_mode(new_mode: String) -> void:
	mode = new_mode


func start_blocking(new_windows: Array, texts: Dictionary) -> void:
	windows = new_windows
	focus_texts = texts


func stop_blocking() -> void:
	windows = []


func set_daily_limit(minutes: int, texts: Dictionary) -> void:
	daily_limit = minutes
	limit_texts = texts


func set_reminder(minutes: int, texts: Dictionary) -> void:
	reminder = minutes
	reminder_texts = texts


func used_minutes_today() -> int:
	return 12
