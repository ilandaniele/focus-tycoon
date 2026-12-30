extends TestCase

var _world: ParkWorld
var _tapped: Array[String] = []


func before_each() -> void:
	GameState.reset_for_tests("user://test_animal_flow/", FakeClock.new())
	Economy.grant("test:fund", {"coins": 5000, "nature": 500, "xp": 5000}, "test")
	_world = load("res://scenes/world/park_world.tscn").instantiate()
	Engine.get_main_loop().root.add_child(_world)
	_tapped.clear()
	_world.animal_tapped.connect(func(uid: String, _actor: AnimalActor) -> void: _tapped.append(uid))


func after_each() -> void:
	_world.free()


func _adopt(species_id: String, enclosure_id: String) -> AnimalActor:
	var cell := GameState.park.nearest_free_cell(IsoGrid.size_of(Config.item(enclosure_id)), Vector2i(14, 14))
	var enclosure: Dictionary = ParkService.buy_and_place(enclosure_id, cell)
	var animal: Dictionary = ParkService.adopt(species_id, enclosure["uid"])
	assert_true(animal["ok"], species_id)
	return _world._actors[GameState.park.animals.keys().back()]


func test_tapping_an_animal_greets_it_instead_of_opening_the_enclosure() -> void:
	var opened: Array[String] = []
	_world.object_tapped.connect(func(uid: String, _part: String) -> void: opened.append(uid))
	var rabbit := _adopt("rabbit", "enclosure_meadow")
	_world._on_tapped(rabbit.position + Vector2(0, -10))
	assert_eq(_tapped.size(), 1)
	assert_eq(opened.size(), 0)


func test_small_animals_keep_a_finger_sized_touch_area() -> void:
	var ladybug := _adopt("ladybug", "enclosure_insectarium")
	ladybug.scale = Vector2.ONE
	assert_true(ladybug.hits(ladybug.position + Vector2(AnimalActor.MIN_TOUCH_SIDE / 2.0 - 4.0, -8)))
	assert_false(ladybug.hits(ladybug.position + Vector2(200, 0)))


func test_swimmers_get_the_water_material_and_flyers_hover() -> void:
	var fish := _adopt("clownfish", "enclosure_aquarium")
	assert_eq(fish.get_node("Sprite2D").material.shader, AnimalActor.SWIMMER_SHADER)
	var bee := _adopt("bee", "enclosure_insectarium")
	assert_eq(bee.get_node("Sprite2D").position.y, -AnimalActor.FLY_HEIGHT)
	assert_eq(bee.get_node("Sprite2D").material.shader, AnimalActor.ANIMAL_SHADER)


func test_every_species_moves_in_a_known_way() -> void:
	for species: Dictionary in Config.species.values():
		var moves: String = species.get("moves", "walk")
		assert_true(AnimalGestures.BY_MOVES.has(moves), species["id"])
		assert_eq(moves == "swim", species["biome"] == "water", species["id"])


func test_the_tag_of_an_animal_from_an_old_save_shows_only_its_name() -> void:
	var rabbit := _adopt("rabbit", "enclosure_meadow")
	var uid: String = GameState.park.animals.keys().back()
	assert_eq(_tag_lines(rabbit, uid).size(), 2)
	GameState.park.animals[uid].erase("start_xp")
	assert_eq(_tag_lines(rabbit, uid), [AnimalNameDialog.label_for(uid)])


func _tag_lines(actor: AnimalActor, uid: String) -> Array:
	var host := Control.new()
	Engine.get_main_loop().root.add_child(host)
	var tag := AnimalTag.open(host, actor, uid)
	var lines := tag.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	host.free()
	return lines
