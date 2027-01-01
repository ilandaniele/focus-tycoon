class_name SurpriseChest
extends RefCounted


static func is_eligible(tuning: Dictionary, session: Dictionary) -> bool:
	return session["status"] == "completed" and float(session["effective_min"]) >= float(tuning["min_minutes"])


static func sessions_until_boost(tuning: Dictionary, finished_today: int) -> int:
	var every := int(tuning["boost_every"])
	return every - finished_today % every


static func roll(tuning: Dictionary, session: Dictionary, number_today: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s@%d" % [session["id"], int(session["ended_at"])])
	var boosted := number_today % int(tuning["boost_every"]) == 0
	var tiers: Array = tuning["tiers"].slice(1 if boosted else 0)
	var weights := PackedFloat32Array(tiers.map(func(tier: Dictionary) -> float: return tier["weight"]))
	var tier: Dictionary = tiers[rng.rand_weighted(weights)]
	return {"tier": tier["id"], "reward": {"coins": _between(rng, tier["coins"]), "nature": _between(rng, tier["nature"])}}


## Now and then a chest also brings something that cannot be bought. Empty when it does not.
static func find(tuning: Dictionary, session: Dictionary, left: Array) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("find@%s@%d" % [session["id"], int(session["ended_at"])])
	if left.is_empty() or rng.randf() >= float(tuning["find_chance"]):
		return ""
	return left[rng.randi_range(0, left.size() - 1)]


static func merge(tuning: Dictionary, rolls: Array) -> Dictionary:
	var order: Array = tuning["tiers"].map(func(tier: Dictionary) -> String: return tier["id"])
	var best := 0
	var total := {"coins": 0, "nature": 0}
	for entry: Dictionary in rolls:
		best = maxi(best, order.find(entry["tier"]))
		for resource: String in total:
			total[resource] += int(entry["reward"][resource])
	return {"tier": order[best], "reward": total}


static func _between(rng: RandomNumberGenerator, bounds: Array) -> int:
	return rng.randi_range(int(bounds[0]), int(bounds[1]))
