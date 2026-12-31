class_name AppBlockStatus
extends RefCounted

enum Step { UNAVAILABLE, PICK, PERMISSION, CHOOSE, READY }

const TONE := "Calm"
const ANIMAL := "tortoise"


static func step() -> Step:
	var blocker := Platform.app_blocker
	if not blocker.is_supported():
		return Step.UNAVAILABLE
	if blocker.selected_count() == 0:
		return Step.PICK
	if not blocker.has_permissions():
		return Step.PERMISSION
	var settings := GameState.settings
	return Step.READY if limit_min() > 0 or settings["app_block"] or int(settings["app_reminder_min"]) > 0 else Step.CHOOSE


static func limit_min() -> int:
	return int(GameState.settings["app_limit_min"])


static func summary() -> String:
	match step():
		Step.UNAVAILABLE:
			var stops_timer := not is_phone() and Platform.session_guard.is_supported()
			return UIKit.t("app_block.tile_computer" if stops_timer else "app_block.tile_unavailable")
		Step.PICK:
			return UIKit.t("app_block.tile_pick")
		Step.PERMISSION:
			return UIKit.t("app_block.permission_title")
		Step.CHOOSE:
			return UIKit.t("app_block.tile_choose")
	if limit_min() > 0:
		return UIKit.fmt("app_block.limit_status", [Platform.app_blocker.used_minutes_today(), limit_min()])
	return UIKit.t("app_block.ready_focus" if GameState.settings["app_block"] else "app_block.ready_remind")


static func unsupported_text(on_phone: bool, can_stop_timer: bool) -> String:
	if on_phone:
		return UIKit.t("app_block.android_only")
	return UIKit.t("app_block.computer_timer" if can_stop_timer else "app_block.computer_browser")


static func is_phone() -> bool:
	return ["mobile", "web_android", "web_ios"].any(OS.has_feature)


static func usage_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.theme_type_variation = TONE + "Progress"
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.01
	bar.custom_minimum_size = Vector2(0, 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func fill_bar(bar: ProgressBar) -> void:
	bar.visible = step() == Step.READY and limit_min() > 0
	if bar.visible:
		bar.value = minf(Platform.app_blocker.used_minutes_today() / float(limit_min()), 1.0)
