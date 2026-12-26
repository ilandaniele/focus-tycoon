extends TestCase


func test_progress_counts_distinct_items_of_each_garden() -> void:
	var park := ParkModel.new(10, 10)
	park.place("a", "rose", Vector2i.ONE, Vector2i(1, 1))
	park.place("b", "rose", Vector2i.ONE, Vector2i(2, 1))
	park.place("c", "bench", Vector2i.ONE, Vector2i(3, 1))
	assert_eq(Gardens.progress({"rose": ["rose", "bench", "arch"], "desert": ["cactus"]}, park), {"garden_rose": 2, "garden_desert": 0})


func test_every_garden_has_a_reachable_achievement() -> void:
	for id: String in Config.gardens:
		var metric := Gardens.METRIC_PREFIX + id
		var defs: Array = Config.objectives["achievements"].filter(func(def: Dictionary) -> bool: return def["metric"] == metric)
		assert_eq(defs.size(), 1, metric)
		assert_eq(int(defs[0]["target"]), Config.gardens[id].size(), metric)
		for item_id: String in Config.gardens[id]:
			assert_false(Config.item(item_id).is_empty(), item_id)
			assert_true(Config.required_entitlement(Config.item(item_id)).is_empty(), "%s must be free" % item_id)


func test_items_for_metric_ignores_other_metrics() -> void:
	assert_eq(Gardens.items_for_metric(Config.gardens, "animals_total"), [])
	assert_eq(Gardens.items_for_metric(Config.gardens, "garden_rose"), Config.gardens["rose"])
