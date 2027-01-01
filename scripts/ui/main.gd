extends Node

const SCREEN_SCENES := {
	"focus": "res://scenes/ui/focus_screen.tscn",
	"meditation": "res://scenes/ui/meditation_screen.tscn",
	"build": "res://scenes/ui/build_catalog.tscn",
	"stats": "res://scenes/ui/stats_screen.tscn",
	"rewards": "res://scenes/ui/rewards_screen.tscn",
	"shop": "res://scenes/ui/shop_screen.tscn",
	"profile": "res://scenes/ui/profile_screen.tscn",
	"apps": "res://scenes/ui/apps_screen.tscn",
}
const PARK_MAX_FPS := 60
const SAVER_MAX_FPS := 30
const BENCHMARK_FLAG := "--benchmark"
const REPEATED_BACK_MS := 200

@onready var _world: Variant = $ParkWorld
@onready var _hud: Hud = $UI/HUD
@onready var _host: Control = $UI/ScreenHost
@onready var _tutorial: TutorialOverlay = $UI/TutorialOverlay
@onready var _toasts: Toasts = $UI/Toasts
@onready var _dialogs: Control = $UI/Dialogs

var _screen: ScreenBase
var _sheet: ObjectSheet
var _animal_tag: AnimalTag
var _summary_buffer: Array[Dictionary] = []
var _modal_queue: Array[Callable] = []
var _modal_open: bool = false
var _perf_overlay: PerfOverlay
var _waiting_toasts: Array[String] = []
var _tray_place: Dictionary = {}
var _gift_day := ""
var _last_back_ms: int = -REPEATED_BACK_MS


func _ready() -> void:
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_theme()
	_apply_safe_area()
	_apply_frame_rate()
	get_viewport().size_changed.connect(_apply_safe_area)
	GameState.settings_changed.connect(_on_setting_changed)
	_hud.bind_world(_world)
	_hud.open_requested.connect(open_screen)
	_hud.start_requested.connect(_start_session)
	_hud.prize_requested.connect(_take_prize)
	_tutorial.bind(_hud, _world)
	_world.carry_placed.connect(_return_to_tray)
	_world.object_tapped.connect(_on_object_tapped)
	_world.animal_tapped.connect(_on_animal_tapped)
	_world.tap_resolved.connect(_on_tap_resolved)
	_world.nothing_tapped.connect(_dismiss_sheet)
	_world.edit_started.connect(_set_sheet_visible.bind(false))
	_world.edit_finished.connect(_on_edit_finished)
	Economy.level_up.connect(_on_level_up)
	Economy.achievement_earned.connect(_on_achievement)
	FocusService.focus_finished.connect(_on_focus_finished)
	FocusService.phase_changed.connect(_on_phase_changed)
	MeditationService.finished.connect(_on_meditation_finished)
	for service: Node in [FocusService, MeditationService]:
		service.started.connect(AwayPause.offer_once.bind(_dialogs))
	_collect_pending_summaries()
	_resume_ambient()
	ParkService.lay_starter_park()
	_world.rebuild()
	_tutorial.start_if_needed()
	_greet()
	RedeemLink.redeem_pending(_dialogs)
	if StoreLink.pending():
		open_screen("shop")
	GameState.state_loaded.connect(_sync_perf_overlay)
	if OS.is_debug_build() and _benchmark_requested():
		GameState.start_benchmark()


## What waits for the player when they come back: last week, and the gift of the day.
func _greet() -> void:
	Reminder.refresh()
	if not GameState.progress["tutorial_done"]:
		return
	var recap := WeekRecapDialog.take()
	if not recap.is_empty():
		_modal_queue.append(WeekRecapDialog.show_card.bind(_dialogs, recap))
	var is_busy: bool = FocusService.is_active() or MeditationService.is_active()
	if Economy.has_daily_gift() and _gift_day != GameState.today() and not is_busy:
		_gift_day = GameState.today()
		_modal_queue.append(DailyGiftDialog.show_card.bind(_dialogs))
	_pump_modals.call_deferred()


func _benchmark_requested() -> bool:
	return OS.get_cmdline_user_args().has(BENCHMARK_FLAG) or OS.get_cmdline_args().has(BENCHMARK_FLAG)


func _sync_perf_overlay() -> void:
	if GameState.benchmark_active and _perf_overlay == null:
		_perf_overlay = PerfOverlay.new()
		add_child(_perf_overlay)


func open_screen(screen_name: String) -> void:
	close_screen()
	_dismiss_sheet()
	var scene: PackedScene = load(SCREEN_SCENES[screen_name])
	_screen = scene.instantiate()
	_screen.close_requested.connect(close_screen)
	_screen.open_requested.connect(open_screen)
	if screen_name == "build":
		_screen.connect("placement_requested", _begin_placement)
		_screen.connect("adopt_requested", _begin_adopt)
		_screen.connect("draw_requested", _begin_draw)
		_screen.connect("carry_requested", _begin_carry)
	_host.add_child(_screen)
	_tutorial.show_over(screen_name, _screen)
	UIKit.fade_in(_screen)
	_show_park_behind(_screen.backdrop())


func _start_session(mode: String) -> void:
	open_screen(mode)
	_screen.call("start_saved")


func _open_catalog_at(id: String) -> void:
	open_screen("build")
	_screen.call("show_item", id)


func _take_prize(prize: Dictionary) -> void:
	if prize["kind"] == "species":
		_begin_adopt(prize["id"])
	else:
		_begin_placement(prize["id"])


func _begin_carry(kind: String, id: String, screen_pos: Vector2) -> void:
	_tray_place = _screen.get("place")
	close_screen()
	_world.carry(kind, id, screen_pos)


func _return_to_tray() -> void:
	if _tutorial.visible and _tutorial.step() == TutorialOverlay.PRACTICE:
		return
	open_screen("build")
	if GameState.progress["tutorial_done"]:
		_screen.call("return_to", _tray_place)


func close_screen() -> void:
	if _screen == null:
		return
	_host.remove_child(_screen)
	_screen.queue_free()
	_screen = null
	_tutorial.show_over("")
	_show_park_behind(ScreenBase.Backdrop.LIVE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_system_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_greet()


func _on_system_back() -> void:
	var is_repeat := Time.get_ticks_msec() - _last_back_ms < REPEATED_BACK_MS
	if is_repeat:
		return
	if not go_back():
		Platform.move_to_background()
	_last_back_ms = Time.get_ticks_msec()


func go_back() -> bool:
	var dialog := ModalDialog.topmost(get_tree())
	if dialog != null:
		dialog.close()
	elif _screen != null:
		_screen.go_back()
	elif is_instance_valid(_sheet) and not _sheet.is_queued_for_deletion():
		_dismiss_sheet()
	else:
		return _hud.go_back()
	return true


func _show_park_behind(backdrop: ScreenBase.Backdrop) -> void:
	var is_live := backdrop == ScreenBase.Backdrop.LIVE
	_world.set_active(is_live)
	_world.visible = backdrop != ScreenBase.Backdrop.NONE
	_hud.visible = is_live
	_hud.set_quiet("tray", is_live and _screen != null)
	OS.low_processor_usage_mode = not is_live
	_apply_frame_rate()


func _apply_frame_rate() -> void:
	var saving: bool = _screen != null or GameState.settings.get("battery_saver", false)
	Engine.max_fps = SAVER_MAX_FPS if saving else PARK_MAX_FPS


func _apply_theme() -> void:
	var theme := ThemeFactory.build()
	for root: Control in [_hud, _host, _tutorial, _toasts, _dialogs]:
		root.theme = theme


func _apply_safe_area() -> void:
	for root: Control in [_hud, _tutorial]:
		SafeArea.inset_full_rect(root)
	_toasts.inset(SafeArea.current(get_viewport()))


func _on_setting_changed(key: String) -> void:
	match key:
		"text_scale":
			_apply_theme()
		"battery_saver":
			_apply_frame_rate()


func _begin_placement(item_id: String) -> void:
	close_screen()
	_world.begin_placement(item_id)


func _begin_draw(item_id: String) -> void:
	close_screen()
	_world.begin_draw(item_id)


func _begin_adopt(species_id: String) -> void:
	close_screen()
	_world.begin_adopt_target(species_id)


func _on_tap_resolved(result: Dictionary) -> void:
	if not result.get("ok", false):
		UIKit.toast_error(self, str(result.get("error", "")))


func _on_object_tapped(uid: String, part: String) -> void:
	_dismiss_sheet()
	_world.select(uid, part)
	var sound: String = Config.item(GameState.park.objects[uid]["item_id"]).get("sound", "")
	if sound != "":
		AudioService.hear(sound)
	_sheet = ObjectSheet.open(_host, _world, uid, part)
	var reason := "sheet%d" % _sheet.get_instance_id()
	_hud.launcher.set_hidden(reason, true)
	_sheet.tree_exited.connect(_hud.launcher.set_hidden.bind(reason, false))
	_reveal_selected(uid)


func _reveal_selected(uid: String) -> void:
	await get_tree().process_frame
	if is_instance_valid(_sheet) and GameState.park.objects.has(uid):
		_world.reveal(uid, _sheet.get_global_rect().position.y)


func _set_sheet_visible(shown: bool) -> void:
	if is_instance_valid(_sheet):
		_sheet.visible = shown


func _on_edit_finished(result: Dictionary) -> void:
	if result["error"] != "":
		UIKit.toast_error(self, result["error"])
	if not is_instance_valid(_sheet):
		return
	if result["ok"]:
		_on_object_tapped(_sheet.uid, _sheet.part)
	else:
		_set_sheet_visible(true)


func _on_animal_tapped(uid: String, actor: AnimalActor) -> void:
	_dismiss_sheet()
	_animal_tag = AnimalTag.open(_host, actor, uid)


func _dismiss_sheet() -> void:
	if is_instance_valid(_animal_tag):
		_animal_tag.queue_free()
	if is_instance_valid(_sheet):
		_sheet.queue_free()
		_world.deselect()
	_sheet = null


func _on_achievement(id: String) -> void:
	_waiting_toasts.append(UIKit.fmt("hud.achievement", [tr("ach." + id)]))
	_pump_modals.call_deferred()


func _on_level_up(level: int, unlocked: Array) -> void:
	_modal_queue.append(LevelUpDialog.show_card.bind(_dialogs, level, unlocked, _open_catalog_at))
	_pump_modals.call_deferred()


func _on_focus_finished(record: Dictionary, reward: Dictionary) -> void:
	_summary_buffer.append({"kind": "focus", "record": record, "reward": reward})
	_flush_summaries.call_deferred()


func _on_phase_changed(_state: int) -> void:
	_flush_summaries.call_deferred()


func _on_meditation_finished(record: Dictionary, reward: Dictionary) -> void:
	_summary_buffer.append({"kind": "meditation", "record": record, "reward": reward})
	_flush_summaries.call_deferred()


func _collect_pending_summaries() -> void:
	for summary: Dictionary in FocusService.take_pending_summaries():
		_summary_buffer.append({"kind": "focus", "record": summary["record"], "reward": summary["reward"]})
	_flush_summaries.call_deferred()


func _flush_summaries() -> void:
	if _summary_buffer.is_empty() or FocusService.is_active():
		return
	var entries := _summary_buffer.duplicate()
	_summary_buffer.clear()
	AudioService.stop_ambient()
	AudioService.play_sfx("bell")
	_modal_queue.push_front(SummaryDialog.show_entries.bind(_dialogs, entries))
	_pump_modals()


func _resume_ambient() -> void:
	if FocusService.is_active():
		AudioService.play_ambient(GameState.settings.get("ambient_id", "none"))


## The chest of a session always opens before the level it unlocked.
func _pump_modals() -> void:
	if not _summary_buffer.is_empty() and not FocusService.is_active():
		_flush_summaries()
		return
	if _modal_open:
		return
	if _modal_queue.is_empty():
		for text in _waiting_toasts:
			_toasts.push(text)
		_waiting_toasts.clear()
		return
	_modal_open = true
	var dialog: ModalDialog = _modal_queue.pop_front().call()
	dialog.closed.connect(_on_modal_closed)


func _on_modal_closed() -> void:
	_modal_open = false
	_pump_modals.call_deferred()
