extends TestCase


func test_a_season_can_cross_new_year() -> void:
	var christmas: Array = Config.seasons["christmas"]
	assert_true(Seasons.is_open(christmas, "2026-12-31"))
	assert_true(Seasons.is_open(christmas, "2027-01-06"))
	assert_false(Seasons.is_open(christmas, "2027-01-07"))
	assert_false(Seasons.is_open(christmas, "2026-11-30"))


func test_a_season_with_two_windows_is_open_in_both_halves_of_the_world() -> void:
	for day: String in ["2026-04-10", "2026-10-10"]:
		assert_true(Seasons.is_open(Config.seasons["spring"], day), day)
	assert_eq(Seasons.current(Config.seasons, "2026-07-01"), [] as Array[String])


func test_every_season_named_in_the_catalog_has_dates() -> void:
	for item: Dictionary in Config.catalog.values():
		if item.has("season"):
			assert_true(Config.seasons.has(item["season"]), item["id"])


func test_noon_is_clear_and_midnight_joins_both_ends_of_the_day() -> void:
	assert_eq(DaySky.tint(Config.sky, 12.0), Color.WHITE)
	assert_eq(DaySky.tint(Config.sky, 0.0), DaySky.tint(Config.sky, 24.0))
	assert_true(DaySky.is_night(Config.sky, 23.0))
	assert_true(DaySky.is_night(Config.sky, 3.0))
	assert_false(DaySky.is_night(Config.sky, 12.0))


func test_the_weather_holds_for_a_few_hours() -> void:
	assert_eq(DaySky.weather(Config.sky, "2026-12-31", 9.0), DaySky.weather(Config.sky, "2026-12-31", 11.9))
	var seen := {}
	for day in 60:
		seen[DaySky.weather(Config.sky, DayKey.add_days("2026-01-01", day), 12.0)] = true
	assert_eq(seen.size(), 3)


func test_the_train_goes_round_without_jumps() -> void:
	var loop := RailRoute.loop(Rect2i(4, 4, 6, 5))
	assert_eq(loop.size(), 18)
	var corners := 0
	for index in loop.size():
		var step := loop[index] - loop[index - 1]
		assert_eq(absi(step.x) + absi(step.y), 1)
		if RailRoute.corner(loop[index - 1] - loop[index], loop[(index + 1) % loop.size()] - loop[index]) >= 0:
			corners += 1
	assert_eq(corners, 4)


func test_the_recap_covers_the_week_before_monday() -> void:
	assert_eq(DayKey.weekday(WeekRecap.week_start("2026-12-31")), 0)
	assert_true(WeekRecap.build([], "2026-12-28", 0).is_empty())


func test_finds_are_rare_and_always_the_same_for_a_session() -> void:
	var tuning: Dictionary = Config.rewards["surprise"]
	var hits := 0
	for index in 1000:
		var session := {"id": "s%d" % index, "ended_at": 1000 + index}
		var found := SurpriseChest.find(tuning, session, ["a", "b"])
		assert_eq(found, SurpriseChest.find(tuning, session, ["a", "b"]))
		hits += 1 if found != "" else 0
	assert_true(hits > 40 and hits < 130, str(hits))
	assert_eq(SurpriseChest.find(tuning.merged({"find_chance": 1.0}, true), {"id": "x", "ended_at": 1}, []), "")


func test_one_short_session_always_buys_something_new() -> void:
	var earned := 25 * int(Config.economy["focus"]["coins_per_min"])
	var payable := Config.catalog.values().filter(func(item: Dictionary) -> bool:
		return int(item["unlock_level"]) == 1 and not item["premium"] and not item.get("found", false) and not item.has("season") \
			and int(item["cost"]["coins"]) <= earned and int(item["cost"]["nature"]) == 0)
	var shelves := {}
	for item: Dictionary in payable:
		shelves[Config.shelf_of(item)] = true
	assert_true(payable.size() >= 10, str(payable.size()))
	assert_true(shelves.size() >= 3, str(shelves.keys()))
