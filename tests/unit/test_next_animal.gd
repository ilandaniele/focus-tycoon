extends TestCase

const SPECIES: Array = [
	{"id": "rabbit", "unlock_level": 1, "cost": {"coins": 50, "nature": 10}},
	{"id": "ladybug", "unlock_level": 1, "cost": {"coins": 60, "nature": 12}},
	{"id": "duck", "unlock_level": 2, "cost": {"coins": 180, "nature": 35}},
]


func test_picks_the_cheapest_species_the_park_lacks() -> void:
	assert_eq(NextAnimal.pick(SPECIES, [], 1, [])["id"], "rabbit")
	assert_eq(NextAnimal.pick(SPECIES, ["rabbit"], 1, [])["id"], "ladybug")


func test_prefers_a_species_that_already_has_a_home() -> void:
	assert_eq(NextAnimal.pick(SPECIES, ["rabbit"], 2, ["duck"])["id"], "duck")


func test_locked_species_are_never_offered_and_a_full_collection_starts_over() -> void:
	assert_eq(NextAnimal.pick(SPECIES, ["rabbit", "ladybug"], 1, ["duck"])["id"], "rabbit")


func test_missing_lists_only_the_gaps() -> void:
	var cost := {"coins": 180, "nature": 35}
	assert_eq(NextAnimal.missing(cost, {"coins": 140, "nature": 40}), {"coins": 40})
	assert_true(NextAnimal.missing(cost, {"coins": 180, "nature": 35}).is_empty())


func test_progress_averages_the_resources() -> void:
	assert_near(NextAnimal.progress({"coins": 100, "nature": 10}, {"coins": 50, "nature": 90}), 0.75, 0.001)


func test_minutes_left_adds_calm_for_the_nature_focus_does_not_cover() -> void:
	var economy := {"focus": {"coins_per_min": 2, "nature_per_min": 0.1}, "meditation": {"nature_per_min": 2}}
	assert_eq(NextAnimal.minutes_left(economy, {"coins": 50}), 25)
	assert_eq(NextAnimal.minutes_left(economy, {"coins": 50, "nature": 10}), 29)
	assert_eq(NextAnimal.minutes_left(economy, {"nature": 3}), 2)
