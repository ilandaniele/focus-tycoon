class_name VisitorCrowd
extends RefCounted

const VISITOR_SCENE := preload("res://scenes/world/visitor_actor.tscn")

var _visitors: Array[VisitorActor] = []


func visitors() -> Array[VisitorActor]:
	return _visitors


func forget() -> void:
	_visitors.clear()


func refresh(entities: Node2D, ground: TileMapLayer, park: ParkModel) -> void:
	var tuning: Dictionary = Config.economy["visitors"]
	var cells := VisitorRoutes.route_cells(park, Config.catalog)
	var spawns := VisitorRoutes.spawn_cells(park, Config.catalog)
	var views := VisitorRoutes.viewing_cells(park, Config.catalog)
	var count := VisitorRoutes.visitor_count(park, Config.catalog, tuning)
	while _visitors.size() > count:
		_visitors.pop_back().queue_free()
	for visitor in _visitors:
		visitor.set_routes(cells, views, spawns)
	var variants: Array = tuning["variants"]
	var outfits: Array = tuning["outfits"]
	while _visitors.size() < count:
		var visitor: VisitorActor = VISITOR_SCENE.instantiate()
		entities.add_child(visitor)
		visitor.setup_visitor(variants.pick_random(), Color.html(outfits[_visitors.size() % outfits.size()]), ground, cells, views, spawns)
		_visitors.append(visitor)
