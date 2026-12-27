extends TestCase

var _tuning: Dictionary


func before_each() -> void:
	_tuning = Config.rewards["surprise"]


func _session(id: String, minutes: float = 25.0, status: String = "completed") -> Dictionary:
	return {"id": id, "ended_at": 1000, "effective_min": minutes, "status": status}


func test_only_completed_sessions_of_enough_minutes_qualify() -> void:
	assert_true(SurpriseChest.is_eligible(_tuning, _session("a", 15.0)))
	assert_false(SurpriseChest.is_eligible(_tuning, _session("a", 14.0)))
	assert_false(SurpriseChest.is_eligible(_tuning, _session("a", 60.0, "interrupted")))


func test_same_session_always_rolls_the_same_surprise() -> void:
	assert_eq(SurpriseChest.roll(_tuning, _session("s_9#1"), 1), SurpriseChest.roll(_tuning, _session("s_9#1"), 1))


func test_every_third_session_of_the_day_is_never_common() -> void:
	var tiers := {}
	for index in 300:
		assert_true(SurpriseChest.roll(_tuning, _session("s_%d" % index), 3)["tier"] != "common")
		tiers[SurpriseChest.roll(_tuning, _session("s_%d" % index), 1)["tier"]] = true
	assert_eq(tiers.size(), 3)


func test_countdown_to_the_better_surprise() -> void:
	assert_eq(SurpriseChest.sessions_until_boost(_tuning, 0), 3)
	assert_eq(SurpriseChest.sessions_until_boost(_tuning, 2), 1)
	assert_eq(SurpriseChest.sessions_until_boost(_tuning, 3), 3)


func test_merge_adds_rewards_and_keeps_the_best_tier() -> void:
	var merged := SurpriseChest.merge(_tuning, [
		{"tier": "rare", "reward": {"coins": 20, "nature": 2}}, {"tier": "common", "reward": {"coins": 5, "nature": 0}}])
	assert_eq(merged, {"tier": "rare", "reward": {"coins": 25, "nature": 2}})
