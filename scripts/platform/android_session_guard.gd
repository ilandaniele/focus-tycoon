class_name AndroidSessionGuard
extends SessionGuardBackend

var _native: Object


func _init(native: Object) -> void:
	_native = native


func is_supported() -> bool:
	return _native.isSupported()


func has_permission() -> bool:
	return _native.hasUsageAccess()


func request_permission() -> void:
	_native.requestUsageAccess()


func watch(plan: Dictionary) -> void:
	_native.watchSession(JSON.stringify(plan))


func stop() -> void:
	_native.stopWatching()


func left_at() -> int:
	return _native.leftAt()


func clear_left() -> void:
	_native.clearLeft()
