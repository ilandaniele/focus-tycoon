class_name RewardsTrack
extends RefCounted


static func points(tuning: Dictionary, xp: int, claims: Dictionary) -> int:
	var total := xp
	for kind: String in claims:
		total += int(claims[kind]) * int(tuning["bonus_points"][kind])
	return total


static func progress(tuning: Dictionary, total_points: int, claimed: int) -> Dictionary:
	var step := int(tuning["milestone_points"])
	var reached := floori(total_points / float(step))
	var into := total_points % step
	return {"points": total_points, "reached": reached, "claimed": claimed, "pending": maxi(reached - claimed, 0),
		"into": into, "step": step, "missing": step - into}


static func gift(tuning: Dictionary, number: int) -> Dictionary:
	var gifts: Array = tuning["gifts"]
	return gifts[(number - 1) % gifts.size()]
