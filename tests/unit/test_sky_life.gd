extends TestCase


func test_birds_follow_the_kinds_of_enclosure() -> void:
	assert_eq(SkyLife.kinds(Config.sky_birds, []), ["swallow"])
	assert_eq(SkyLife.kinds(Config.sky_birds, ["", "forest", "forest", "savanna"]), ["swallow", "macaw", "toucan", "hawk"])


func test_every_bird_has_a_flight_and_art() -> void:
	var named: Array = Config.sky_birds["everywhere"].duplicate()
	for biome: String in Config.sky_birds["by_biome"]:
		assert_true(Config.items_in("enclosure").any(func(item: Dictionary) -> bool: return item["biome"] == biome), biome)
		named.append_array(Config.sky_birds["by_biome"][biome])
	for bird: String in named:
		assert_true(Config.sky_birds["birds"].has(bird), bird)
		for strip in ["walk", "walk_away"]:
			assert_true(ResourceLoader.exists("res://assets/flyers/%s_%s.png" % [bird, strip]), bird)


func test_routes_cross_the_park_along_its_diagonals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for turn in 20:
		var route := SkyLife.route(Rect2(-1000, 0, 2000, 1000), rng)
		var way := route[1] - route[0]
		assert_near(absf(way.y / way.x), 0.5, 0.001)
		assert_true(absf(way.x) >= 2000.0)
