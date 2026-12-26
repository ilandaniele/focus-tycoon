class_name Gardens
extends RefCounted

const METRIC_PREFIX := "garden_"


static func progress(gardens: Dictionary, park: ParkModel) -> Dictionary:
	var placed: Dictionary = {}
	for entry: Dictionary in park.objects.values():
		placed[entry["item_id"]] = true
	var totals: Dictionary = {}
	for id: String in gardens:
		var found: Array = gardens[id].filter(func(item_id: String) -> bool: return placed.has(item_id))
		totals[METRIC_PREFIX + id] = found.size()
	return totals


static func items_for_metric(gardens: Dictionary, metric: String) -> Array:
	return gardens.get(metric.trim_prefix(METRIC_PREFIX), []) if metric.begins_with(METRIC_PREFIX) else []
