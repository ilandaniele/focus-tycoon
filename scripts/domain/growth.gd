class_name Growth
extends RefCounted


static func stage(tuning: Dictionary, gained_xp: int) -> int:
	var reached := 0
	for threshold: Variant in tuning["stage_xp"]:
		if gained_xp >= int(threshold):
			reached += 1
	return reached


static func scale(tuning: Dictionary, gained_xp: int) -> float:
	return float(tuning["stage_scale"][stage(tuning, gained_xp)])


static func xp_to_next(tuning: Dictionary, gained_xp: int) -> int:
	var thresholds: Array = tuning["stage_xp"]
	var current := stage(tuning, gained_xp)
	return 0 if current >= thresholds.size() else int(thresholds[current]) - gained_xp
