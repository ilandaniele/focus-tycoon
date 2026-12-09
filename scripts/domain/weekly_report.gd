class_name WeeklyReport
extends RefCounted

const WINDOW_DAYS := 28


static func build(sessions: Array, today: String, tz: int, top_hours: int) -> Dictionary:
	var week_start := DayKey.add_days(today, -DayKey.weekday(today))
	var last_week_start := DayKey.add_days(week_start, -7)
	var window_start := DayKey.add_days(today, 1 - WINDOW_DAYS)
	var report: Dictionary = {"this_week_min": 0.0, "last_week_min": 0.0}
	var by_hour: Dictionary = {}
	var by_weekday: Dictionary = {}
	for session: Dictionary in sessions:
		var started: int = int(session["started_at"]) + tz
		var day := DayKey.of(started, 0)
		var minutes := float(session["effective_min"])
		if day >= week_start and day <= today:
			report["this_week_min"] = float(report["this_week_min"]) + minutes
		elif day >= last_week_start and day < week_start:
			report["last_week_min"] = float(report["last_week_min"]) + minutes
		if day < window_start or day > today:
			continue
		var hour: int = posmod(started, DayKey.SECONDS_PER_DAY) / 3600
		by_hour[hour] = float(by_hour.get(hour, 0.0)) + minutes
		var weekday := DayKey.weekday(day)
		by_weekday[weekday] = float(by_weekday.get(weekday, 0.0)) + minutes
	report["best_hours"] = _ranked(by_hour).slice(0, top_hours)
	var weekdays := _ranked(by_weekday)
	report["best_weekday"] = -1 if weekdays.is_empty() else weekdays[0]
	return report


static func _ranked(totals: Dictionary) -> Array:
	var keys := totals.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return float(totals[a]) > float(totals[b]) or (totals[a] == totals[b] and a < b))
	return keys
