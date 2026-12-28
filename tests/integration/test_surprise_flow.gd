extends TestCase

var clock: FakeClock


func before_each() -> void:
	clock = FakeClock.new()
	GameState.reset_for_tests("user://test_surprise_flow/", clock)


func _finish_session(minutes: int) -> void:
	FocusService.start(minutes, "study")
	clock.advance(minutes * 60)
	FocusService.tick_now()


func test_finished_session_gives_one_surprise_once() -> void:
	assert_false(Economy.has_surprise())
	_finish_session(25)
	assert_true(Economy.has_surprise())
	var before := Economy.balance("coins")
	var surprise := Economy.open_surprises()
	assert_eq(Economy.balance("coins"), before + int(surprise["reward"]["coins"]))
	assert_true(int(surprise["reward"]["coins"]) > 0)
	assert_false(Economy.has_surprise())
	assert_eq(Economy.open_surprises()["reward"], {"coins": 0, "nature": 0})


func test_short_session_gives_no_surprise() -> void:
	_finish_session(5)
	assert_false(Economy.has_surprise())


func test_third_session_of_the_day_is_the_better_one() -> void:
	for index in 2:
		_finish_session(15)
		Economy.open_surprises()
	assert_eq(Economy.sessions_until_better_surprise(), 1)
	_finish_session(15)
	assert_true(Economy.open_surprises()["tier"] != "common")
