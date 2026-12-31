extends Node

const ANDROID_RUNTIME := "AndroidRuntime"

var store: StoreService = MockStore.new()
var app_blocker: AppBlockerBackend = AppBlockerBackend.new()
var session_guard: SessionGuardBackend = SessionGuardBackend.new()
var _notifications: NotificationBackend = NullNotificationBackend.new()


func _ready() -> void:
	if ClosedTestStore.available():
		store = ClosedTestStore.new()
	elif GooglePlayStore.available():
		store = GooglePlayStore.new(_attach(BillingClient.new()))
	elif AppleStore.available():
		store = AppleStore.new(AppleStore.native_kit())
	if PluginNotificationBackend.available():
		_notifications = PluginNotificationBackend.new(_attach(NotificationScheduler.new()))
	if NativeAppBlocker.available():
		app_blocker = NativeAppBlocker.new(Engine.get_singleton(NativeAppBlocker.SINGLETON))
		if OS.get_name() == "Android":
			session_guard = AndroidSessionGuard.new(Engine.get_singleton(NativeAppBlocker.SINGLETON))
	elif WebSessionGuard.available():
		session_guard = WebSessionGuard.new()
	print("Platform backends: %s, %s, %s" % [_name(store), _name(_notifications), _name(app_blocker)])


func haptic(ms: int) -> void:
	if not GameState.settings.get("vibration", true):
		return
	if not DisplayServer.is_touchscreen_available():
		return
	Input.vibrate_handheld(ms)


func keep_screen_on(enabled: bool) -> void:
	DisplayServer.screen_set_keep_on(enabled)


func move_to_background() -> void:
	if Engine.has_singleton(ANDROID_RUNTIME):
		Engine.get_singleton(ANDROID_RUNTIME).getActivity().moveTaskToBack(true)


func schedule_notification(id: String, in_s: int, title: String, body: String, repeat_s: int = 0) -> void:
	_notifications.schedule(id, in_s, title, body, repeat_s)


func cancel_notification(id: String) -> void:
	_notifications.cancel(id)


func request_notification_permission() -> void:
	_notifications.request_permission()


func sync_app_block(windows: Array) -> void:
	app_blocker.set_mode(GameState.settings["app_block_mode"])
	app_blocker.set_daily_limit(int(GameState.settings["app_limit_min"]), AppBlockTexts.shield())
	app_blocker.set_reminder(int(GameState.settings["app_reminder_min"]), AppBlockTexts.shield())
	if app_block_ready() and not windows.is_empty():
		app_blocker.start_blocking(windows, AppBlockTexts.shield())
	else:
		app_blocker.stop_blocking()


func watch_session(kind: String, windows: Array, notification_ids: Array = []) -> void:
	if not session_guard.is_supported():
		return
	if windows.is_empty():
		session_guard.stop()
		return
	session_guard.watch({
		"windows": windows,
		"pauses": GameState.settings["away_pause"],
		"grace_s": int(Config.economy["away_grace_s"]),
		"alarms": notification_ids.map(PluginNotificationBackend.numeric_id),
		"texts": AppBlockTexts.guard(kind),
	})


func take_left_at() -> int:
	var at := session_guard.left_at()
	if at > 0:
		session_guard.clear_left()
	return at


func app_block_ready() -> bool:
	return GameState.settings.get("app_block", false) and app_blocker.is_supported() \
		and app_blocker.has_permissions() and app_blocker.selected_count() > 0


func _attach(child: Node) -> Node:
	add_child(child)
	return child


func _name(backend: RefCounted) -> String:
	return backend.get_script().get_global_name()
