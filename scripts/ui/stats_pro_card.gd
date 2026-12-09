class_name StatsProCard
extends RefCounted

const DAYS := 30
const CHART_HEIGHT := 300.0


static func add(column: VBoxContainer, today: String, tz: int) -> void:
	var card := UIKit.card(column)
	if not Platform.store.has_entitlement(StoreService.PREMIUM):
		card.add_child(UIKit.section_title(UIKit.t("stats_pro.title")))
		card.add_child(UIKit.label(UIKit.t("stats_pro.locked"), "MutedLabel", true))
		return
	card.add_child(UIKit.section_title(UIKit.t("stats_pro.last_30_days")))
	var chart := BarChart.new()
	chart.compact = true
	chart.custom_minimum_size = Vector2(0, CHART_HEIGHT)
	chart.days = Stats.daily_focus_minutes(GameState.focus_sessions, today, DAYS, tz)
	card.add_child(chart)
	for line in _record_lines(Stats.records(GameState.focus_sessions, tz)):
		card.add_child(UIKit.label(line, "", true))


static func _record_lines(records: Dictionary) -> Array[String]:
	var lines: Array[String] = [UIKit.fmt("stats_pro.total", [roundi(float(records["total_min"])), int(records["sessions"])])]
	if records["best_day"] == "":
		return lines
	var day: String = records["best_day"]
	lines.append(UIKit.fmt("stats_pro.best_day", [day.substr(8, 2), day.substr(5, 2), roundi(float(records["best_day_min"]))]))
	lines.append(UIKit.fmt("stats_pro.longest", [roundi(float(records["longest_min"]))]))
	lines.append(UIKit.fmt("stats_pro.top_hour", [int(records["top_hour"])]))
	lines.append(UIKit.fmt("stats_pro.best_streak", [int(records["best_streak"])]))
	return lines
