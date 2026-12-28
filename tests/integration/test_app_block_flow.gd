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


func test_reminders_are_off_by_default() -> void:
	FocusService.sync_app_block()
	assert_eq(blocker.reminder, 0)


func test_reminders_reach_the_phone_without_a_session_or_a_limit() -> void:
	GameState.set_setting("app_reminder_min", 5)
	FocusService.sync_app_block()
	assert_eq(blocker.reminder, 5)
	assert_eq(blocker.daily_limit, 0)
	assert_true(blocker.windows.is_empty())
	for key: String in ["remind_title", "remind_body", "remind_notification", "alert_channel"]:
		assert_true(blocker.reminder_texts.has(key), key)
		assert_false(String(blocker.reminder_texts[key]).begins_with("app_block."), key)


func test_focus_block_and_daily_limit_work_together() -> void:
	GameState.set_setting("app_limit_min", 15)
	GameState.set_setting("app_block", true)
	FocusService.start(25, "study")
	assert_eq(blocker.windows.size(), 1)
	FocusService.interrupt()
	assert_true(blocker.windows.is_empty())
	assert_eq(blocker.daily_limit, 15)


func test_opening_a_chosen_app_interrupts_by_default() -> void:
	FocusService.sync_app_block()
	assert_eq(blocker.mode, "interrupt")


func test_chosen_mode_reaches_the_phone_with_its_texts() -> void:
	GameState.set_setting("app_block_mode", "notify")
	GameState.set_setting("app_block", true)
	FocusService.start(25, "study")
	assert_eq(blocker.mode, "notify")
	for key: String in ["pass", "alert_title", "alert_body", "alert_channel"]:
		assert_true(blocker.focus_texts.has(key), key)
		assert_false(String(blocker.focus_texts[key]).begins_with("app_block."), key)


func test_every_mode_has_a_name_and_an_explanation() -> void:
	for mode: String in AppBlockCard.MODES:
		for key: String in ["app_block.mode_" + mode, "app_block.mode_%s_help" % mode]:
			assert_false(String(TranslationServer.translate(key)).begins_with("app_block."), key)


func test_daily_limit_survives_a_reload() -> void:
	GameState.set_setting("app_limit_min", 60)
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(int(GameState.settings["app_limit_min"]), 60)
