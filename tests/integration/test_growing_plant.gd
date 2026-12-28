extends TestCase


func test_plant_grows_with_progress_and_never_passes_full_size() -> void:
	GameState.settings["reduce_motion"] = true
	var plant := GrowingPlant.new("tree_oak")
	assert_near(plant.shown_scale(), GrowingPlant.SEED_SCALE)
	plant.grow(0.5)
	assert_near(plant.shown_scale(), 0.65, 0.011)
	plant.grow(3.0)
	assert_near(plant.shown_scale(), 1.0, 0.001)
	plant.free()


func test_plant_hides_when_the_screen_has_no_room() -> void:
	var plant := GrowingPlant.new("tree_oak")
	assert_eq(plant.get_combined_minimum_size().y, 0.0)
	plant.size = Vector2(700, GrowingPlant.SIDE - 1.0)
	assert_false(plant.fits())
	plant.size.y = GrowingPlant.SIDE
	assert_true(plant.fits())
	plant.free()


func test_plant_is_free_unlocked_and_stable_for_a_session() -> void:
	for index in 30:
		var id := GrowingPlant.choose(1, "s_%d" % index)
		var item: Dictionary = Config.item(id)
		assert_eq(id, GrowingPlant.choose(1, "s_%d" % index))
		assert_true(int(item["unlock_level"]) <= 1)
		assert_eq(Config.required_entitlement(item), "")
