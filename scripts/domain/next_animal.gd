class_name NextAnimal
extends RefCounted


## The cheapest unlocked species the park lacks; those with a free home in `homes` go first.
static func pick(species: Array, owned: Array, level: int, homes: Array) -> Dictionary:
	var unlocked := species.filter(func(entry: Dictionary) -> bool: return int(entry["unlock_level"]) <= level)
	var missing := unlocked.filter(func(entry: Dictionary) -> bool: return entry["id"] not in owned)
	var candidates := missing if not missing.is_empty() else unlocked
	var housed := candidates.filter(func(entry: Dictionary) -> bool: return entry["id"] in homes)
	return _cheapest(housed if not housed.is_empty() else candidates)


static func missing(cost: Dictionary, balances: Dictionary) -> Dictionary:
	var result := {}
	for resource: String in cost:
		var gap := int(cost[resource]) - int(balances.get(resource, 0))
		if gap > 0:
			result[resource] = gap
	return result


## Focus covers the coins; calm covers the nature that focus leaves behind.
static func minutes_left(economy: Dictionary, gaps: Dictionary) -> int:
	var focus: Dictionary = economy["focus"]
	var focus_minutes := ceilf(float(gaps.get("coins", 0)) / float(focus["coins_per_min"]))
	var nature_left := maxf(0.0, float(gaps.get("nature", 0)) - floorf(focus_minutes * float(focus["nature_per_min"])))
	return int(focus_minutes + ceilf(nature_left / float(economy["meditation"]["nature_per_min"])))


static func progress(cost: Dictionary, balances: Dictionary) -> float:
	var saved := 0.0
	for resource: String in cost:
		saved += clampf(float(balances.get(resource, 0)) / maxf(float(cost[resource]), 1.0), 0.0, 1.0)
	return saved / maxi(cost.size(), 1)


static func _cheapest(entries: Array) -> Dictionary:
	var best := {}
	for entry: Dictionary in entries:
		if best.is_empty() or int(entry["cost"]["coins"]) < int(best["cost"]["coins"]):
			best = entry
	return best
