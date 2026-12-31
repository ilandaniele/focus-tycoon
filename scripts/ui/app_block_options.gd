class_name AppBlockOptions
extends VBoxContainer

signal changed

const LIMITS_MIN: Array[int] = [0, 15, 30, 60, 120]
const MODES: Array[String] = ["notify", "interrupt", "strict"]
const REMINDER_MIN := 5

var _mode_help: Label


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	_build_limit(UIKit.card(self))
	_build_mode(UIKit.card(self))
	_build_extras(UIKit.card(self))


static func limit_choices(current: int) -> Array[int]:
	var choices := LIMITS_MIN.duplicate()
	if not choices.has(current):
		choices.append(current)
		choices.sort()
	return choices


func _build_limit(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("app_block.limit")))
	var options := limit_choices(AppBlockStatus.limit_min()).map(func(minutes: int) -> Dictionary:
		return {"id": minutes, "text": _limit_text(minutes)})
	card.add_child(UIKit.chips(options, AppBlockStatus.limit_min(), func(minutes: int) -> void:
		_apply("app_limit_min", minutes, minutes > 0), "ChipButton", true))


func _limit_text(minutes: int) -> String:
	if minutes == 0:
		return UIKit.t("app_block.no_limit")
	return UIKit.fmt("ui.hours", [int(minutes / 60.0)]) if minutes % 60 == 0 else UIKit.fmt("ui.minutes", [minutes])


func _build_mode(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("app_block.mode")))
	var options := MODES.map(func(mode: String) -> Dictionary: return {"id": mode, "text": UIKit.t("app_block.mode_" + mode)})
	card.add_child(UIKit.segmented(options, GameState.settings["app_block_mode"], _set_mode))
	_mode_help = UIKit.label("", "MutedLabel", true)
	card.add_child(_mode_help)
	_refresh_help()


func _build_extras(card: VBoxContainer) -> void:
	card.add_child(UIKit.switch_row(UIKit.t("app_block.enabled"), GameState.settings["app_block"], func(enabled: bool) -> void:
		_apply("app_block", enabled, enabled)))
	card.add_child(UIKit.switch_row(UIKit.t("app_block.remind"), int(GameState.settings["app_reminder_min"]) > 0, _set_reminder))
	card.add_child(UIKit.label(UIKit.t("app_block.remind_help"), "MutedLabel", true))


func _refresh_help() -> void:
	_mode_help.text = UIKit.t("app_block.mode_%s_help" % GameState.settings["app_block_mode"])


func _set_mode(mode: String) -> void:
	if mode == "notify":
		Platform.request_notification_permission()
	_apply("app_block_mode", mode, false)
	_refresh_help()


func _set_reminder(enabled: bool) -> void:
	if enabled:
		Platform.request_notification_permission()
	_apply("app_reminder_min", REMINDER_MIN if enabled else 0, enabled)


func _apply(setting: String, value: Variant, needs_permissions: bool) -> void:
	GameState.set_setting(setting, value)
	if needs_permissions and not Platform.app_blocker.has_permissions():
		AppBlockHero.ask_permission(self)
	FocusService.sync_app_block()
	changed.emit()
