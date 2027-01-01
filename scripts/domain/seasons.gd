class_name Seasons
extends RefCounted


## Windows are [first, last] pairs of "MM-DD". One whose last day comes before the first crosses New Year.
static func is_open(windows: Array, day: String) -> bool:
	var today := day.substr(5)
	return windows.any(func(window: Array) -> bool:
		var from: String = window[0]
		var until: String = window[1]
		if from <= until:
			return today >= from and today <= until
		return today >= from or today <= until)


static func current(seasons: Dictionary, day: String) -> Array[String]:
	var found: Array[String] = []
	found.assign(seasons.keys().filter(func(id: String) -> bool: return is_open(seasons[id], day)))
	return found
