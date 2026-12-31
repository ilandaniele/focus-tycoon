extends TestCase


func test_box_breathing_goes_through_its_phases_and_starts_again() -> void:
	var pattern := BreathPattern.new(Config.meditations["box"])
	assert_eq(pattern.at(0)["name"], "inhale")
	assert_eq(pattern.at(5)["name"], "hold")
	assert_eq(pattern.at(9)["name"], "exhale")
	assert_eq(pattern.at(16)["name"], "inhale")


func test_guided_exercises_show_their_prompts_in_order() -> void:
	var pattern := BreathPattern.new(Config.meditations["pause"])
	assert_eq(pattern.at(0)["prompt"], "med.pause.p1")
	assert_eq(pattern.at(20)["prompt"], "med.pause.p2")


func test_the_lungs_fill_hold_and_empty() -> void:
	var pattern := BreathPattern.new(Config.meditations["box"])
	assert_eq(BreathPattern.lung_amount(pattern.at(2), 2.0, 0.0), 0.5)
	assert_eq(BreathPattern.lung_amount(pattern.at(5), 5.5, 0.9), 0.9)
	assert_eq(BreathPattern.lung_amount(pattern.at(9), 9.0, 1.0), 0.75)
