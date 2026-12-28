extends TestCase

const TUNING := {
	"milestone_points": 100,
	"bonus_points": {"daily": 10, "mission": 20},
	"gifts": [{"coins": 5}, {"nature": 1}],
}


func test_points_add_xp_and_bonuses() -> void:
	assert_eq(RewardsTrack.points(TUNING, 50, {"daily": 3, "mission": 2}), 120)
	assert_eq(RewardsTrack.points(TUNING, 0, {}), 0)


func test_progress_counts_pending_gifts_and_distance_to_the_next() -> void:
	assert_eq(RewardsTrack.progress(TUNING, 250, 1), {
		"points": 250, "reached": 2, "claimed": 1, "pending": 1, "into": 50, "step": 100, "missing": 50})
	assert_eq(RewardsTrack.progress(TUNING, 0, 0)["pending"], 0)


func test_pending_is_never_negative() -> void:
	assert_eq(RewardsTrack.progress(TUNING, 100, 3)["pending"], 0)


func test_gifts_repeat_forever() -> void:
	assert_eq(RewardsTrack.gift(TUNING, 1), {"coins": 5})
	assert_eq(RewardsTrack.gift(TUNING, 2), {"nature": 1})
	assert_eq(RewardsTrack.gift(TUNING, 3), {"coins": 5})


func test_gifts_never_pay_xp() -> void:
	for gift: Dictionary in Config.rewards["gifts"]:
		assert_false(gift.has("xp"))


func test_gifts_stay_a_small_part_of_a_medium_day() -> void:
	var medium_day_points := 125 + 3 * int(Config.rewards["bonus_points"]["daily"])
	var gifts: Array = Config.rewards["gifts"]
	var coins := 0
	for gift: Dictionary in gifts:
		coins += int(gift.get("coins", 0))
	var coins_per_day := float(coins) / gifts.size() * medium_day_points / float(Config.rewards["milestone_points"])
	assert_true(coins_per_day <= 293 * 0.15, "%.1f coins a day" % coins_per_day)
