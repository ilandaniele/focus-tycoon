extends Node

const DATA_DIR := "res://data/"

var economy: Dictionary = {}
var catalog: Dictionary = {}
var expansions: Array = []
var species: Dictionary = {}
var animal_strides: Dictionary = {}
var meditations: Dictionary = {}
var objectives: Dictionary = {}
var store_offers: Dictionary = {}
var focus_pro: Dictionary = {}
var rewards: Dictionary = {}
var gardens: Dictionary = {}
var sky_birds: Dictionary = {}
var sky: Dictionary = {}
var seasons: Dictionary = {}


func _ready() -> void:
	economy = ConfigLoader.load_json(DATA_DIR + "economy.json")
	var catalog_file: Dictionary = ConfigLoader.load_json(DATA_DIR + "catalog.json")
	catalog = _by_id(catalog_file["items"])
	ParkLayer.learn(catalog)
	expansions = catalog_file["expansions"]
	species = _by_id(ConfigLoader.load_json(DATA_DIR + "species.json")["species"])
	animal_strides = ConfigLoader.load_json(DATA_DIR + "animal_strides.json")
	meditations = _by_id(ConfigLoader.load_json(DATA_DIR + "meditations.json")["exercises"])
	objectives = ConfigLoader.load_json(DATA_DIR + "objectives.json")
	store_offers = ConfigLoader.load_json(DATA_DIR + "store_offers.json")
	focus_pro = ConfigLoader.load_json(DATA_DIR + "focus_pro.json")
	rewards = ConfigLoader.load_json(DATA_DIR + "rewards.json")
	gardens = ConfigLoader.load_json(DATA_DIR + "gardens.json")
	sky_birds = ConfigLoader.load_json(DATA_DIR + "sky_birds.json")
	sky = ConfigLoader.load_json(DATA_DIR + "sky.json")
	seasons = ConfigLoader.load_json(DATA_DIR + "seasons.json")


func item(id: String) -> Dictionary:
	return catalog.get(id, {})


func required_entitlement(definition: Dictionary) -> String:
	return "premium" if definition["premium"] else definition.get("entitlement", "")


func gift_number(definition: Dictionary) -> int:
	return int(definition.get("gift_number", 0))


func gift_items() -> Array:
	return catalog.values().filter(func(definition: Dictionary) -> bool: return gift_number(definition) > 0)


func items_of_product(product: String) -> Array:
	if product.is_empty():
		return []
	return catalog.values().filter(func(definition: Dictionary) -> bool: return required_entitlement(definition) == product)


func found_items() -> Array:
	return catalog.values().filter(func(definition: Dictionary) -> bool: return definition.get("found", false))


## Where an item is shown in the catalog. What an item is stays in its category.
func shelf_of(definition: Dictionary) -> String:
	return "season" if definition.has("season") else definition.get("shelf", definition["category"])


func items_on(shelf: String) -> Array:
	return catalog.values().filter(func(definition: Dictionary) -> bool: return shelf_of(definition) == shelf)


func items_in(category: String) -> Array:
	return catalog.values().filter(func(definition: Dictionary) -> bool: return definition["category"] == category)


func species_by_unlock() -> Array:
	var ordered: Array = species.values()
	ordered.sort_custom(_unlocks_before)
	return ordered


func _unlocks_before(a: Dictionary, b: Dictionary) -> bool:
	if a["unlock_level"] != b["unlock_level"]:
		return a["unlock_level"] < b["unlock_level"]
	return a["cost"]["coins"] < b["cost"]["coins"]


func _by_id(definitions: Array) -> Dictionary:
	var result: Dictionary = {}
	for definition: Dictionary in definitions:
		result[definition["id"]] = definition
	return result
