class_name WeekRecap
extends RefCounted


static func week_start(day: String) -> String:
	return DayKey.add_days(day, -DayKey.weekday(day))


## Focus of the seven days before a Monday, or nothing when there was none.
static func build(sessions: Array, monday: String, tz: int) -> Dictionary:
	var first := DayKey.add_days(monday, -7)
	var last := DayKey.add_days(monday, -1)
	var summary := Stats.summary(sessions, first, last, tz)
	if float(summary["total_min"]) <= 0.0:
		return {}
	return {"minutes": roundi(float(summary["total_min"])), "sessions": int(summary["completed"]), "days": Stats.daily_focus_minutes(sessions, last, 7, tz)}
