class_name AppBlockCard
extends VBoxContainer

const LIMITS_MIN: Array[int] = [0, 15, 30, 60, 90, 120]
const REMINDERS_MIN: Array[int] = [0, 1, 5, 10, 15]
const MODES: Array[String] = ["notify", "interrupt", "strict"]

var _status: Label
var _usage: Label
var _mode_help: Label
var _usage_bar: ProgressBar
var _grant_button: Button
var _pick_button: Button


func _ready() -> void:
	var card := UIKit.card(self)
	card.add_child(UIKit.section_title(UIKit.t("app_block.section")))
	if not Platform.app_blocker.is_supported():
		card.add_child(UIKit.label(UIKit.t("app_block.android_only"), "", true))
		return
	card.add_child(UIKit.label(UIKit.t("app_block.section_body"), "MutedLabel", true))
	_pick_button = UIKit.button("", func() -> void: Platform.app_blocker.pick_apps(AppBlockTexts.picker()))
	card.add_child(_pick_button)
	_build_reminder(card)
	_build_limit(card)
	card.add_child(UIKit.switch_row(UIKit.t("app_block.enabled"), GameState.settings["app_block"], _set_focus_block))
	_build_mode(card)
	_status = UIKit.label("", "", true)
	card.add_child(_status)
	_grant_button = UIKit.primary_button(UIKit.t("app_block.grant"), _confirm_permissions)
	card.add_child(_grant_button)
	card.add_child(UIKit.button(UIKit.t("app_block.usage"), func() -> void: Platform.app_blocker.show_usage_report(AppBlockTexts.usage())))
	Platform.app_blocker.selection_changed.connect(refresh.unbind(1))
	Platform.app_blocker.permissions_changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _status != null:
		refresh()


func refresh() -> void:
	var blocker := Platform.app_blocker
	var granted := blocker.has_permissions()
	var limit: int = GameState.settings["app_limit_min"]
	_status.text = UIKit.t(_status_key(granted, blocker.selected_count()))
	_mode_help.text = UIKit.t("app_block.mode_%s_help" % GameState.settings["app_block_mode"])
	_grant_button.visible = not granted
	_pick_button.text = UIKit.fmt("app_block.pick", [blocker.selected_count()])
	var used := blocker.used_minutes_today()
	_usage.visible = limit > 0 and granted and used >= 0
	_usage_bar.visible = _usage.visible
	if _usage.visible:
		_usage.text = UIKit.fmt("app_block.limit_status", [used, limit])
		_usage_bar.value = minf(used / float(limit), 1.0)
	FocusService.sync_app_block()


func _status_key(granted: bool, selected: int) -> String:
	if not granted:
		return "app_block.permission_missing"
	return "app_block.no_apps" if selected == 0 else "app_block.permission_ok"


func _build_reminder(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("app_block.remind")))
	card.add_child(UIKit.label(UIKit.t("app_block.remind_help"), "MutedLabel", true))
	card.add_child(UIKit.chips(_minute_options(REMINDERS_MIN, "app_block.remind_every"), GameState.settings["app_reminder_min"], _set_reminder))


func _minute_options(choices: Array[int], text_key: String) -> Array:
	return choices.map(func(minutes: int) -> Dictionary:
		return {"id": minutes, "text": UIKit.t("ui.off") if minutes == 0 else UIKit.fmt(text_key, [minutes])})


func _build_limit(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("app_block.limit")))
	card.add_child(UIKit.label(UIKit.t("app_block.limit_help"), "MutedLabel", true))
	card.add_child(UIKit.chips(_minute_options(LIMITS_MIN, "ui.minutes"), GameState.settings["app_limit_min"], _set_limit))
	_usage = UIKit.label("", "", true)
	card.add_child(_usage)
	_usage_bar = ProgressBar.new()
	_usage_bar.show_percentage = false
	_usage_bar.max_value = 1.0
	_usage_bar.step = 0.01
	_usage_bar.custom_minimum_size = Vector2(0, 16)
	card.add_child(_usage_bar)


func _build_mode(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("app_block.mode")))
	var options := MODES.map(func(mode: String) -> Dictionary: return {"id": mode, "text": UIKit.t("app_block.mode_" + mode)})
	card.add_child(UIKit.segmented(options, GameState.settings["app_block_mode"], _set_mode))
	_mode_help = UIKit.label("", "MutedLabel", true)
	card.add_child(_mode_help)


func _set_mode(mode: String) -> void:
	GameState.set_setting("app_block_mode", mode)
	if mode == "notify":
		Platform.request_notification_permission()
	refresh()


func _set_limit(minutes: int) -> void:
	_apply("app_limit_min", minutes, minutes > 0)


func _set_reminder(minutes: int) -> void:
	if minutes > 0:
		Platform.request_notification_permission()
	_apply("app_reminder_min", minutes, minutes > 0)


func _set_focus_block(enabled: bool) -> void:
	_apply("app_block", enabled, enabled)


func _apply(setting: String, value: Variant, needs_permissions: bool) -> void:
	GameState.set_setting(setting, value)
	if needs_permissions and not Platform.app_blocker.has_permissions():
		_confirm_permissions()
	refresh()


func _confirm_permissions() -> void:
	var dialog := ModalDialog.open(self, UIKit.t("app_block.disclosure_title"))
	dialog.body.add_child(UIKit.label(UIKit.t("app_block.disclosure_android"), "", true))
	dialog.add_button(UIKit.t("app_block.disclosure_accept"), true, Platform.app_blocker.request_permissions)
	dialog.add_button(UIKit.t("app_block.disclosure_cancel"), false)
