extends TestCase

const HOUR := 3600


func _session(day: String, hour: int, minutes: float) -> Dictionary:
	var start := DayKey.to_unix(day) + hour * HOUR
	return {"effective_min": minutes, "started_at": start, "ended_at": start + int(minutes * 60), "status": "completed", "mode": "study"}


func test_report_compares_this_week_with_last_week() -> void:
	var sessions: Array = [_session("2026-12-09", 9, 30.0), _session("2026-12-03", 9, 20.0), _session("2026-11-20", 9, 99.0)]
	var report := WeeklyReport.build(sessions, "2026-12-09", 0, 3)
	assert_near(report["this_week_min"], 30.0)
	assert_near(report["last_week_min"], 20.0)


func test_report_ranks_best_hours_and_weekday_from_last_four_weeks() -> void:
	var sessions: Array = [
		_session("2026-12-08", 21, 50.0), _session("2026-12-01", 21, 50.0),
		_session("2026-12-07", 9, 60.0), _session("2026-12-09", 15, 10.0),
		_session("2026-10-01", 3, 500.0),
	]
	var report := WeeklyReport.build(sessions, "2026-12-09", 0, 2)
	assert_eq(report["best_hours"], [21, 9])
	assert_eq(report["best_weekday"], 1)


func test_report_with_no_sessions() -> void:
	var report := WeeklyReport.build([], "2026-12-09", 0, 3)
	assert_eq(report["best_hours"], [])
	assert_eq(report["best_weekday"], -1)
	assert_near(report["this_week_min"], 0.0)


func test_report_respects_timezone() -> void:
	var sessions: Array = [_session("2026-12-09", 23, 30.0)]
	var report := WeeklyReport.build(sessions, "2026-12-10", 2 * HOUR, 1)
	assert_eq(report["best_hours"], [1])
