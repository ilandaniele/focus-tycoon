class_name NativeAppBlocker
extends AppBlockerBackend

const SINGLETON := "AppBlocker"

var _native: Object


static func available() -> bool:
	return Engine.has_singleton(SINGLETON)


func _init(native: Object) -> void:
	_native = native
	_native.connect("selection_changed", func(count: int) -> void: selection_changed.emit(count))
	if _native.has_signal("permissions_changed"):
		_native.connect("permissions_changed", permissions_changed.emit)


func is_supported() -> bool:
	return OS.get_name() == "Android" and _native.isSupported()


func has_permissions() -> bool:
	return _native.hasPermissions()


func request_permissions() -> void:
	_native.requestPermissions()


func selected_count() -> int:
	return _native.selectedCount()


func pick_apps(texts: Dictionary) -> void:
	_native.pickApps(JSON.stringify(texts))


func set_mode(mode: String) -> void:
	if is_supported():
		_native.setMode(mode)


func start_blocking(windows: Array, texts: Dictionary) -> void:
	_native.startBlocking(JSON.stringify(windows), JSON.stringify(texts))


func stop_blocking() -> void:
	_native.stopBlocking()


func set_daily_limit(minutes: int, texts: Dictionary) -> void:
	if is_supported():
		_native.setDailyLimit(minutes, JSON.stringify(texts))


func set_reminder(minutes: int, texts: Dictionary) -> void:
	if is_supported():
		_native.setReminder(minutes, JSON.stringify(texts))


func used_minutes_today() -> int:
	return _native.usedMinutesToday()


func show_usage_report(texts: Dictionary) -> void:
	_native.showUsageReport(JSON.stringify(texts))
