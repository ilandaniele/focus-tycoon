class_name DaySky
extends RefCounted

const CLEAR := "clear"


## Colour of the park at an hour of the day, blended between the two nearest key hours.
static func tint(cfg: Dictionary, hour: float) -> Color:
	var keys: Array = cfg["tints"]
	for index in range(1, keys.size()):
		var until := float(keys[index][0])
		if hour <= until:
			var from := float(keys[index - 1][0])
			var along := (hour - from) / (until - from)
			return Color.html(keys[index - 1][1]).lerp(Color.html(keys[index][1]), along)
	return Color.html(keys.back()[1])


static func is_night(cfg: Dictionary, hour: float) -> bool:
	return hour >= float(cfg["night"][0]) or hour < float(cfg["night"][1])


## The same few hours of a day always have the same weather.
static func weather(cfg: Dictionary, day: String, hour: float) -> String:
	var weights: Dictionary = cfg["weather"]["weights"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [day, floori(hour / float(cfg["weather"]["hours"]))])
	return weights.keys()[rng.rand_weighted(PackedFloat32Array(weights.values()))]


static func hour_of(unix: int, tz_offset: int) -> float:
	return posmod(unix + tz_offset, DayKey.SECONDS_PER_DAY) / 3600.0
