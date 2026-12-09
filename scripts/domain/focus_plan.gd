class_name FocusPlan
extends RefCounted


static func plan_day(start_day: String, today: String, config: Dictionary) -> Dictionary:
	var days := int(config["plan_days"])
	var day := 0 if start_day == "" else DayKey.days_between(start_day, today) + 1
	if day < 1 or day > days:
		return {"day": 0, "target_min": 0}
	var progress := float(day - 1) / float(days - 1)
	var minutes := lerpf(float(config["plan_start_min"]), float(config["plan_end_min"]), progress)
	return {"day": day, "target_min": int(snappedf(minutes, float(config["plan_step_min"])))}


static func exam_schedule(today: String, exam_day: String, hours: int, config: Dictionary) -> Array:
	if exam_day == "":
		return []
	var day_count := DayKey.days_between(today, exam_day)
	if day_count <= 0:
		return []
	var rest_every := int(config["exam_rest_every"])
	var study_days: Array[int] = []
	for index in day_count:
		if index % rest_every != rest_every - 1:
			study_days.append(index)
	var sessions := ceili(hours * 60.0 / float(config["exam_session_min"]))
	var cap := int(config["exam_max_sessions_per_day"])
	var per_day: Dictionary = {}
	for position in study_days.size():
		var share := sessions / study_days.size() + (1 if position < sessions % study_days.size() else 0)
		per_day[study_days[position]] = mini(share, cap)
	var schedule: Array = []
	for index in day_count:
		schedule.append({"day": DayKey.add_days(today, index), "sessions": int(per_day.get(index, 0))})
	return schedule
