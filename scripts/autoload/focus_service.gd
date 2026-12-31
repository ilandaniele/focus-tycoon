extends Node

signal started
signal ticked(remaining_s: int)
signal phase_changed(state: int)
signal focus_finished(record: Dictionary, reward: Dictionary)

const PRACTICE_MODE := "practice"
const NOTIFICATION_ID := "focus_phase_%d"

var pending_summaries: Array = []
var paused_by_absence := false

var _ui_timer: Timer


func _ready() -> void:
	_ui_timer = Timer.new()
	_ui_timer.wait_time = 1.0
	_ui_timer.timeout.connect(_on_ui_tick)
	add_child(_ui_timer)
	_ui_timer.start()
	GameState.state_loaded.connect(_on_state_loaded)
	phase_changed.connect(sync_app_block.unbind(1))
	tick_now.call_deferred()
	sync_app_block.call_deferred()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			tick_now()
			GameState.save_now()
			_schedule_phase_notifications()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_cancel_phase_notifications()
			tick_now()


func start(minutes: int, mode: String, cycles: int = 1, break_min: int = 0) -> Dictionary:
	if is_active() or MeditationService.is_active():
		return {"ok": false, "error": "session_active"}
	var focus: Dictionary = Config.economy["focus"]
	if minutes < int(focus["min_minutes"]) or minutes > int(focus["max_minutes"]):
		return {"ok": false, "error": "invalid_minutes"}
	return _begin(minutes, mode, cycles, break_min)


func start_practice() -> Dictionary:
	if is_active() or MeditationService.is_active():
		return {"ok": false, "error": "session_active"}
	return _begin(int(Config.economy["practice"]["minutes"]), PRACTICE_MODE, 1, 0)


func _begin(minutes: int, mode: String, cycles: int, break_min: int) -> Dictionary:
	Platform.take_left_at()
	paused_by_absence = false
	GameState.timer.start(GameState.now(), GameState.new_uid("s"), minutes, mode, cycles, break_min)
	GameState.save_now()
	_platform_call("request_notification_permission", [])
	started.emit()
	phase_changed.emit(state())
	return {"ok": true, "error": ""}


func pause() -> void:
	tick_now()
	GameState.timer.pause(GameState.now())
	_phase_updated()


func resume() -> void:
	paused_by_absence = false
	GameState.timer.resume(GameState.now())
	_phase_updated()


func interrupt() -> void:
	tick_now()
	if not is_active():
		return
	var record := GameState.timer.interrupt(GameState.now())
	if not record.is_empty():
		_finish_record(record)
	_phase_updated()


func skip_break() -> void:
	GameState.timer.skip_break(GameState.now())
	_phase_updated()


func state() -> int:
	return GameState.timer.state


func remaining_s() -> int:
	return GameState.timer.remaining_s(GameState.now())


func is_active() -> bool:
	return state() in [FocusTimer.State.FOCUS, FocusTimer.State.PAUSED, FocusTimer.State.BREAK]


func take_pending_summaries() -> Array:
	var summaries := pending_summaries
	pending_summaries = []
	return summaries


func tick_now() -> void:
	if not is_active():
		return
	_apply_absence()
	_advance(GameState.now())


func _apply_absence() -> void:
	var left_at := Platform.take_left_at()
	if left_at == 0:
		return
	_advance(left_at)
	if state() != FocusTimer.State.FOCUS:
		return
	GameState.timer.pause(left_at)
	paused_by_absence = true
	_phase_updated()


func _advance(until: int) -> void:
	for event: Dictionary in GameState.timer.tick(until):
		_handle_event(event)


func _handle_event(event: Dictionary) -> void:
	match event["type"]:
		"focus_completed":
			_finish_record(event["record"])
		"clock_anomaly":
			if not event["record"].is_empty():
				_finish_record(event["record"])
			phase_changed.emit(state())
		"break_started":
			phase_changed.emit(FocusTimer.State.BREAK)
		"break_completed":
			phase_changed.emit(FocusTimer.State.FOCUS)
		"plan_finished":
			phase_changed.emit(FocusTimer.State.FINISHED)


func _finish_record(record: Dictionary) -> void:
	var key := "focus:" + str(record["id"])
	if GameState.ledger.has_key(key):
		return
	var tz: int = GameState.clock.tz_offset_seconds()
	var day := DayKey.of(int(record["ended_at"]), tz)
	var min_reward: float = float(Config.economy["focus"]["min_reward_minutes"])
	var rewarded_min := Stats.rewarded_focus_minutes(GameState.focus_sessions, day, tz, min_reward)
	var reward := reward_for(record["mode"], float(record["effective_min"]), record["status"] == "completed", rewarded_min)
	GameState.add_focus_session(record)
	Economy.grant(key, {"coins": reward["coins"], "nature": reward["nature"], "xp": reward["xp"]}, "focus")
	pending_summaries.append({"record": record, "reward": reward})
	GameState.save_now()
	focus_finished.emit(record, reward)


func reward_for(mode: String, minutes: float, completed: bool, rewarded_min: float) -> Dictionary:
	if mode == PRACTICE_MODE and completed:
		return Config.economy["practice"]["reward"].duplicate()
	return RewardCalculator.focus_reward(Config.economy, minutes, completed, rewarded_min)


func _phase_updated() -> void:
	GameState.save_now()
	phase_changed.emit(state())
	ticked.emit(remaining_s())


func _schedule_phase_notifications() -> void:
	var now := GameState.now()
	var ends := GameState.timer.phase_ends(now)
	for index in ends.size():
		var key: String = "focus.notify_" + ends[index]["next"]
		_platform_call("schedule_notification", [NOTIFICATION_ID % index, ends[index]["at"] - now, tr(key + "_title"), tr(key + "_body")])


func _cancel_phase_notifications() -> void:
	for id in _phase_notification_ids():
		_platform_call("cancel_notification", [id])


func _phase_notification_ids() -> Array[String]:
	var phases_per_cycle := 2
	var ids: Array[String] = []
	for index in int(GameState.timer.to_dict()["cycles"]) * phases_per_cycle:
		ids.append(NOTIFICATION_ID % index)
	return ids


func sync_app_block() -> void:
	_platform_call("sync_app_block", [GameState.timer.focus_windows(GameState.now())])
	watch_session()


func watch_session() -> void:
	if not MeditationService.is_active():
		Platform.watch_session("focus", GameState.timer.focus_windows(GameState.now()), _phase_notification_ids())


func _platform_call(method: String, args: Array) -> void:
	if has_node("/root/Platform"):
		get_node("/root/Platform").callv(method, args)


func _on_state_loaded() -> void:
	pending_summaries = []
	tick_now.call_deferred()
	sync_app_block.call_deferred()


func _on_ui_tick() -> void:
	if not is_active():
		return
	tick_now()
	ticked.emit(remaining_s())
