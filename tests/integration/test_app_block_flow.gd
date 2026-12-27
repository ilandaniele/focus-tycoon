extends TestCase

var blocker: FakeAppBlocker
var original: AppBlockerBackend


func before_each() -> void:
	GameState.reset_for_tests("user://test_app_block_flow/", FakeClock.new())
	original = Platform.app_blocker
	blocker = FakeAppBlocker.new()
	Platform.app_blocker = blocker


func after_each() -> void:
	Platform.app_blocker = original


func test_daily_limit_is_off_by_default() -> void:
	FocusService.sync_app_block()
	assert_eq(blocker.daily_limit, 0)
	assert_true(blocker.windows.is_empty())


func test_daily_limit_reaches_the_phone_without_a_focus_session() -> void:
	GameState.set_setting("app_limit_min", 30)
	FocusService.sync_app_block()
	assert_eq(blocker.daily_limit, 30)
	assert_true(blocker.windows.is_empty())
	for key: String in ["limit_title", "limit_body", "limit_status", "limit_extend", "limit_warning"]:
		assert_true(blocker.limit_texts.has(key), key)


func test_focus_block_and_daily_limit_work_together() -> void:
	GameState.set_setting("app_limit_min", 15)
	GameState.set_setting("app_block", true)
	FocusService.start(25, "study")
	assert_eq(blocker.windows.size(), 1)
	FocusService.interrupt()
	assert_true(blocker.windows.is_empty())
	assert_eq(blocker.daily_limit, 15)


func test_daily_limit_survives_a_reload() -> void:
	GameState.set_setting("app_limit_min", 60)
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(int(GameState.settings["app_limit_min"]), 60)
