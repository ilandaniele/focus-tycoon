class_name WildLife
extends RefCounted

## Small animals that come on their own once the park has what they like.
const ACTOR_SCENE := preload("res://scenes/world/animal_actor.tscn")

var _groups: Dictionary = {}


static func count(rule: Dictionary, places: int) -> int:
	return mini(int(rule["most"]), ceili(places / float(rule["per"]))) if places >= int(rule["from"]) else 0


static func cells_for(near: String, park: ParkModel) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for entry: Dictionary in park.objects.values():
		if near in [entry["item_id"], Config.item(entry["item_id"])["category"]]:
			cells.append_array(park.cells_of(entry["uid"]))
	return cells


func forget() -> void:
	_groups.clear()


func refresh(entities: Node2D, ground: TileMapLayer, park: ParkModel) -> void:
	for species: String in Config.economy["wild_life"]:
		var rule: Dictionary = Config.economy["wild_life"][species]
		var points: Array[Vector2] = []
		points.assign(cells_for(rule["near"], park).map(ground.map_to_local))
		_fit(species, rule, points, entities)


func _fit(species: String, rule: Dictionary, points: Array[Vector2], entities: Node2D) -> void:
	var group: Array = _groups.get_or_add(species, [])
	var wanted := count(rule, points.size())
	while group.size() > wanted:
		group.pop_back().queue_free()
	for actor: AnimalActor in group:
		actor.set_points(points)
	while group.size() < wanted:
		var actor: AnimalActor = ACTOR_SCENE.instantiate()
		entities.add_child(actor)
		actor.setup(species, "", points, rule.get("moves", ""))
		group.append(actor)
