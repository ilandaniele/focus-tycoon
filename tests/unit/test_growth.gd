extends TestCase

const TUNING := {"stage_xp": [25, 75], "stage_scale": [0.4, 0.7, 1.0]}


func test_stage_advances_when_each_threshold_is_reached() -> void:
	assert_eq(Growth.stage(TUNING, 0), 0)
	assert_eq(Growth.stage(TUNING, 24), 0)
	assert_eq(Growth.stage(TUNING, 25), 1)
	assert_eq(Growth.stage(TUNING, 75), 2)
	assert_eq(Growth.stage(TUNING, 9000), 2)


func test_scale_matches_the_stage() -> void:
	assert_near(Growth.scale(TUNING, 0), 0.4)
	assert_near(Growth.scale(TUNING, 30), 0.7)
	assert_near(Growth.scale(TUNING, 75), 1.0)


func test_xp_to_next_counts_down_and_ends_at_zero() -> void:
	assert_eq(Growth.xp_to_next(TUNING, 0), 25)
	assert_eq(Growth.xp_to_next(TUNING, 30), 45)
	assert_eq(Growth.xp_to_next(TUNING, 75), 0)


func test_configured_stages_always_grow_to_full_size() -> void:
	for kind: String in ["plant", "animal"]:
		var tuning: Dictionary = Config.economy["growth"][kind]
		var thresholds: Array = tuning["stage_xp"]
		var scales: Array = tuning["stage_scale"]
		assert_eq(scales.size(), thresholds.size() + 1, kind)
		assert_near(scales[scales.size() - 1], 1.0)
		for index in range(1, scales.size()):
			assert_true(scales[index] > scales[index - 1], kind)
		for index in range(1, thresholds.size()):
			assert_true(thresholds[index] > thresholds[index - 1], kind)
