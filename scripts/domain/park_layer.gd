class_name ParkLayer
extends RefCounted

## Yards are enclosures. Guests are the plants and ornaments that may stand inside one.
enum Layer { SOLID, YARD, GUEST }

static var _by_item: Dictionary = {}


static func learn(catalog: Dictionary) -> void:
	_by_item.clear()
	for id: String in catalog:
		_by_item[id] = _layer_of(catalog[id])


static func of(item_id: String) -> Layer:
	return _by_item.get(item_id, Layer.SOLID)


static func can_share(one: Layer, other: Layer) -> bool:
	return one != other and one != Layer.SOLID and other != Layer.SOLID


static func _layer_of(item: Dictionary) -> Layer:
	match item["category"]:
		"enclosure":
			return Layer.YARD
		"plant", "decor":
			return Layer.GUEST
	return Layer.SOLID
