extends TestCase

const CONFIG := {"plan_days": 30, "plan_start_min": 15, "plan_end_min": 60, "plan_step_min": 5,
	"exam_session_min": 25, "exam_rest_every": 7, "exam_max_sessions_per_day": 8}


func test_plan_ramps_from_start_to_end_minutes_in_steps() -> void:
	var start := "2026-12-01"
	assert_eq(FocusPlan.plan_day(start, start, CONFIG), {"day": 1, "target_min": 15})
	assert_eq(FocusPlan.plan_day(start, "2026-12-30", CONFIG), {"day": 30, "target_min": 60})
	assert_eq(int(FocusPlan.plan_day(start, "2026-12-15", CONFIG)["target_min"]) % 5, 0)


func test_plan_is_inactive_before_start_or_after_last_day() -> void:
	assert_eq(FocusPlan.plan_day("2026-12-01", "2026-12-31", CONFIG)["day"], 0)
	assert_eq(FocusPlan.plan_day("2026-12-01", "2026-11-30", CONFIG)["day"], 0)
	assert_eq(FocusPlan.plan_day("", "2026-12-01", CONFIG)["day"], 0)


func test_exam_schedule_spreads_sessions_before_the_exam_with_rest_days() -> void:
	var schedule := FocusPlan.exam_schedule("2026-12-01", "2026-12-15", 10, CONFIG)
	assert_eq(schedule.size(), 14)
	assert_eq(schedule[0]["day"], "2026-12-01")
	assert_eq(schedule[13]["day"], "2026-12-14")
	assert_eq(schedule[6]["sessions"], 0)
	assert_eq(schedule[13]["sessions"], 0)
	var total := 0
	for entry: Dictionary in schedule:
		total += int(entry["sessions"])
	assert_eq(total, 24)
	assert_true(int(schedule[0]["sessions"]) >= int(schedule[12]["sessions"]))


func test_exam_schedule_caps_sessions_per_day() -> void:
	var schedule := FocusPlan.exam_schedule("2026-12-01", "2026-12-03", 40, CONFIG)
	assert_eq(schedule.size(), 2)
	assert_eq(schedule[0]["sessions"], 8)
	assert_eq(schedule[1]["sessions"], 8)


func test_exam_schedule_is_empty_when_the_exam_is_today_or_past() -> void:
	assert_eq(FocusPlan.exam_schedule("2026-12-05", "2026-12-05", 10, CONFIG), [])
	assert_eq(FocusPlan.exam_schedule("2026-12-05", "2026-12-01", 10, CONFIG), [])
	assert_eq(FocusPlan.exam_schedule("2026-12-05", "", 10, CONFIG), [])


func test_weekday_starts_on_monday() -> void:
	assert_eq(DayKey.weekday("2026-12-07"), 0)
	assert_eq(DayKey.weekday("2026-12-13"), 6)
	assert_eq(DayKey.weekday("1970-01-01"), 3)


func test_days_between() -> void:
	assert_eq(DayKey.days_between("2026-12-01", "2026-12-15"), 14)
	assert_eq(DayKey.days_between("2026-12-15", "2026-12-01"), -14)
