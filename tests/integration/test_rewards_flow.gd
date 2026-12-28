extends TestCase


func before_each() -> void:
	GameState.reset_for_tests("user://test_rewards_flow/", FakeClock.new())


func _step() -> int:
	return int(Config.rewards["milestone_points"])


func test_new_player_has_no_points() -> void:
	assert_eq(Economy.rewards()["points"], 0)
	assert_eq(Economy.claim_gifts()["error"], "not_done")


func test_xp_opens_gifts_once() -> void:
	Economy.grant("test:xp", {"xp": _step() * 2}, "test")
	var pending: int = Economy.rewards()["pending"]
	assert_true(pending >= 2)
	var coins_before := Economy.balance("coins")
	var result := Economy.claim_gifts()
	assert_true(result["ok"])
	assert_eq(Economy.balance("coins"), coins_before + int(result["reward"].get("coins", 0)))
	assert_eq(Economy.rewards()["pending"], 0)
	assert_eq(Economy.claim_gifts()["error"], "not_done")


func test_claimed_goals_and_missions_add_bonus_points() -> void:
	var before: int = Economy.rewards()["points"]
	Economy.grant("daily:2026-01-01:focus_50_minutes", {"coins": 1}, "objective")
	Economy.grant("mission:deep_focus:0", {"coins": 1}, "mission")
	var bonus: Dictionary = Config.rewards["bonus_points"]
	assert_eq(Economy.rewards()["points"], before + int(bonus["daily"]) + int(bonus["mission"]))


func test_spending_never_removes_points() -> void:
	Economy.grant("test:fund", {"coins": 100, "xp": 50}, "test")
	var before: int = Economy.rewards()["points"]
	Economy.spend("test:spend", {"coins": 100}, "test")
	assert_eq(Economy.rewards()["points"], before)


func test_trophy_needs_its_gift_number() -> void:
	var cell := GameState.park.nearest_free_cell(Vector2i(1, 1), Vector2i(17, 17))
	assert_eq(ParkService.buy_and_place("trophy_bronze", cell)["error"], "gift_locked")
	Economy.grant("test:xp", {"xp": _step() * int(Config.item("trophy_bronze")["gift_number"])}, "test")
	assert_true(ParkService.buy_and_place("trophy_bronze", cell)["ok"])


func test_achievements_list_shows_earned_and_progress() -> void:
	var entries := Economy.achievements()
	assert_eq(entries.size(), Config.objectives["achievements"].size())
	assert_false(entries[0]["earned"])
	GameState.progress["achievements"][entries[0]["id"]] = 1
	assert_true(Economy.achievements()[0]["earned"])
