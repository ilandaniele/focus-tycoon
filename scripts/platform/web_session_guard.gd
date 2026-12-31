class_name WebSessionGuard
extends SessionGuardBackend

const SCRIPT_OBJECT := "sessionGuard"

var _guard: JavaScriptObject


static func available() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.get_interface(SCRIPT_OBJECT) != null


func _init() -> void:
	_guard = JavaScriptBridge.get_interface(SCRIPT_OBJECT)


func is_supported() -> bool:
	return _guard.isSupported()


func has_permission() -> bool:
	return _guard.hasPermission()


func request_permission() -> void:
	_guard.requestPermission()


func watch(plan: Dictionary) -> void:
	_guard.watch(JSON.stringify(plan))


func stop() -> void:
	_guard.stop()


func left_at() -> int:
	return int(_guard.leftAt())


func clear_left() -> void:
	_guard.clearLeft()
