extends TestCase

var clock: FakeClock
var guard: FakeSessionGuard
var original: SessionGuardBackend


func before_each() -> void:
	MeditationService.finish(false)
	clock = FakeClock.new()
	GameState.reset_for_tests("user://test_away_flow/", clock)
	original = Platform.session_guard
	guard = FakeSessionGuard.new()
	Platform.session_guard = guard


func after_each() -> void:
	FocusService.interrupt()
	MeditationService.finish(false)
	Platform.session_guard = original


func test_a_minimized_session_keeps_running() -> void:
	FocusService.start(25, "study")
	assert_eq(guard.plan["windows"], [[clock.t, clock.t + 25 * 60]])
	assert_true(guard.plan["pauses"])
	clock.advance(10 * 60)
	FocusService.tick_now()
	assert_eq(FocusService.remaining_s(), 15 * 60)
	assert_false(FocusService.paused_by_absence)


func test_using_another_app_stops_the_focus_timer_at_that_moment() -> void:
	FocusService.start(25, "study")
	guard.left = clock.t + 5 * 60
	clock.advance(60 * 60)
	FocusService.tick_now()
	assert_eq(FocusService.state(), FocusTimer.State.PAUSED)
	assert_eq(FocusService.remaining_s(), 20 * 60)
	assert_true(FocusService.paused_by_absence)
	assert_true(guard.plan.is_empty())
	assert_eq(guard.left, 0)
	FocusService.resume()
	assert_false(FocusService.paused_by_absence)
	assert_eq(guard.plan["windows"], [[clock.t, clock.t + 20 * 60]])
	clock.advance(20 * 60)
	FocusService.tick_now()
	assert_eq(GameState.focus_sessions[0]["status"], "completed")


func test_leaving_in_the_second_round_keeps_the_first_one() -> void:
	FocusService.start(25, "study", 2, 5)
	guard.left = clock.t + 40 * 60
	clock.advance(90 * 60)
	FocusService.tick_now()
	assert_eq(GameState.focus_sessions.size(), 1)
	assert_eq(FocusService.state(), FocusTimer.State.PAUSED)
	assert_eq(FocusService.remaining_s(), 15 * 60)


func test_an_old_absence_does_not_touch_a_new_session() -> void:
	guard.left = clock.t - 500
	FocusService.start(25, "study")
	FocusService.tick_now()
	assert_eq(FocusService.state(), FocusTimer.State.FOCUS)


func test_the_setting_turns_the_pause_off() -> void:
	GameState.set_setting("away_pause", false)
	FocusService.start(25, "study")
	assert_false(guard.plan["pauses"])


func test_using_another_app_stops_the_meditation() -> void:
	MeditationService.start("coherent", 5)
	assert_eq(guard.plan["windows"], [[clock.t, clock.t + 300]])
	guard.left = clock.t + 90
	clock.advance(200)
	assert_true(MeditationService.check_absence())
	assert_eq(MeditationService.held_seconds(), 110)
	assert_true(guard.plan.is_empty())
	MeditationService.resume()
	assert_eq(guard.plan["windows"], [[clock.t, clock.t + 210]])
	clock.advance(30)
	MeditationService.finish(false)
	assert_eq(GameState.meditation_sessions[0]["seconds"], 120)


func test_focus_and_meditation_never_run_together() -> void:
	FocusService.start(25, "study")
	assert_eq(MeditationService.start("box", 2)["error"], "session_active")
	FocusService.interrupt()
	assert_true(MeditationService.start("box", 2)["ok"])
	assert_eq(FocusService.start(25, "study")["error"], "session_active")


func test_every_guard_text_is_translated() -> void:
	for kind in SessionModes.ALL:
		for text: String in AppBlockTexts.guard(kind).values():
			assert_false(text.begins_with("away."), text)
