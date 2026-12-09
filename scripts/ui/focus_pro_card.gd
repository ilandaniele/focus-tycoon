class_name FocusProCard
extends RefCounted

const SCHEDULE_PREVIEW_DAYS := 7


static func add(column: VBoxContainer, today: String, tz: int, on_change: Callable) -> void:
	var card := UIKit.card(column)
	card.add_child(UIKit.section_title(UIKit.t("focus_pro.title")))
	if not Platform.store.has_entitlement(StoreService.FOCUS_PRO):
		card.add_child(UIKit.label(UIKit.t("focus_pro.locked"), "MutedLabel", true))
		return
	_add_plan(card, today, tz, on_change)
	_add_exam(card, today, on_change)
	_add_report(card, today, tz)


static func _add_plan(card: VBoxContainer, today: String, tz: int, on_change: Callable) -> void:
	card.add_child(UIKit.label(UIKit.t("focus_pro.plan_title"), "HeaderLabel"))
	var start: String = GameState.settings["pro_plan_start"]
	var plan := FocusPlan.plan_day(start, today, Config.focus_pro)
	if int(plan["day"]) > 0:
		card.add_child(UIKit.label(UIKit.fmt("focus_pro.plan_day", [plan["day"], Config.focus_pro["plan_days"], plan["target_min"]]), "", true))
		var done: float = Stats.daily_focus_minutes(GameState.focus_sessions, today, 1, tz)[0]["minutes"]
		card.add_child(UIKit.label(UIKit.fmt("focus_pro.plan_today", [roundi(done)]), "MutedLabel"))
		return
	var key := "focus_pro.plan_start" if start == "" else "focus_pro.plan_restart"
	if start != "":
		card.add_child(UIKit.label(UIKit.t("focus_pro.plan_done"), "", true))
	card.add_child(UIKit.primary_button(UIKit.t(key), _save.bind("pro_plan_start", today, on_change)))


static func _add_exam(card: VBoxContainer, today: String, on_change: Callable) -> void:
	card.add_child(UIKit.label(UIKit.t("focus_pro.exam_title"), "HeaderLabel"))
	var exam_day: String = GameState.settings["exam_day"]
	if exam_day == "":
		var first_day := DayKey.add_days(today, int(Config.focus_pro["exam_default_days"]))
		card.add_child(UIKit.primary_button(UIKit.t("focus_pro.exam_set"), _save.bind("exam_day", first_day, on_change)))
		return
	var days_left := DayKey.days_between(today, exam_day)
	if days_left <= 0:
		card.add_child(UIKit.label(UIKit.t("focus_pro.exam_passed"), "MutedLabel", true))
	else:
		card.add_child(_date_row(exam_day, days_left, on_change))
		card.add_child(UIKit.label(UIKit.t("focus_pro.exam_hours"), "MutedLabel"))
		card.add_child(_hours_chips(on_change))
		_add_schedule(card, today, exam_day)
	card.add_child(UIKit.secondary_button(UIKit.t("focus_pro.exam_clear"), _save.bind("exam_day", "", on_change)))


static func _date_row(exam_day: String, days_left: int, on_change: Callable) -> HBoxContainer:
	var row := UIKit.hbox()
	var text := UIKit.fmt("focus_pro.exam_date", [exam_day.substr(8, 2), exam_day.substr(5, 2), days_left])
	var date_label := UIKit.label(text, "", true)
	date_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(date_label)
	var earlier := UIKit.button("−", _save.bind("exam_day", DayKey.add_days(exam_day, -1), on_change))
	earlier.disabled = days_left <= 1
	row.add_child(earlier)
	row.add_child(UIKit.button("+", _save.bind("exam_day", DayKey.add_days(exam_day, 1), on_change)))
	return row


static func _hours_chips(on_change: Callable) -> ChipGroup:
	var options: Array = []
	for hours: int in Config.focus_pro["exam_hours_options"]:
		options.append({"id": hours, "text": UIKit.fmt("focus_pro.exam_hours_option", [hours])})
	var chips := ChipGroup.new().setup(options, int(GameState.settings["exam_hours"]))
	chips.selected.connect(func(hours: Variant) -> void: _save("exam_hours", hours, on_change))
	return chips


static func _add_schedule(card: VBoxContainer, today: String, exam_day: String) -> void:
	var schedule := FocusPlan.exam_schedule(today, exam_day, int(GameState.settings["exam_hours"]), Config.focus_pro)
	var session_min := int(Config.focus_pro["exam_session_min"])
	for entry: Dictionary in schedule.slice(0, SCHEDULE_PREVIEW_DAYS):
		var day: String = entry["day"]
		var sessions := int(entry["sessions"])
		var text := UIKit.fmt("focus_pro.exam_day_rest", [day.substr(8, 2), day.substr(5, 2)]) if sessions == 0 \
			else UIKit.fmt("focus_pro.exam_day_sessions", [day.substr(8, 2), day.substr(5, 2), sessions, session_min])
		card.add_child(UIKit.label(text))


static func _add_report(card: VBoxContainer, today: String, tz: int) -> void:
	card.add_child(UIKit.label(UIKit.t("focus_pro.report_title"), "HeaderLabel"))
	var report := WeeklyReport.build(GameState.focus_sessions, today, tz, int(Config.focus_pro["report_top_hours"]))
	card.add_child(UIKit.label(UIKit.fmt("focus_pro.report_week", [roundi(float(report["this_week_min"])), roundi(float(report["last_week_min"]))]), "", true))
	var hours: Array = report["best_hours"]
	if hours.is_empty():
		card.add_child(UIKit.label(UIKit.t("focus_pro.report_empty"), "MutedLabel", true))
		return
	var hour_texts: Array = hours.map(func(hour: int) -> String: return UIKit.fmt("focus_pro.hour", [hour]))
	card.add_child(UIKit.label(UIKit.fmt("focus_pro.report_hours", [", ".join(hour_texts)]), "", true))
	card.add_child(UIKit.label(UIKit.fmt("focus_pro.report_day", [UIKit.t("weekday.%d" % int(report["best_weekday"]))]), "", true))


static func _save(key: String, value: Variant, on_change: Callable) -> void:
	GameState.set_setting(key, value)
	on_change.call()
