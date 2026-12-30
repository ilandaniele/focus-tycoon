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
	for mode: String in AppBlockOptions.MODES:
		for key: String in ["app_block.mode_" + mode, "app_block.mode_%s_help" % mode]:
			assert_false(String(TranslationServer.translate(key)).begins_with("app_block."), key)


func test_daily_limit_survives_a_reload() -> void:
	GameState.set_setting("app_limit_min", 60)
	GameState.save_now()
	GameState.load_or_new()
	assert_eq(int(GameState.settings["app_limit_min"]), 60)


func test_a_computer_reads_what_works_there() -> void:
	assert_eq(AppBlockStatus.unsupported_text(true, false), UIKit.t("app_block.android_only"))
	assert_eq(AppBlockStatus.unsupported_text(false, true), UIKit.t("app_block.computer_timer"))
	assert_eq(AppBlockStatus.unsupported_text(false, false), UIKit.t("app_block.computer_browser"))


func test_the_screen_asks_for_one_thing_at_a_time() -> void:
	blocker.apps = 0
	blocker.granted = false
	assert_eq(AppBlockStatus.step(), AppBlockStatus.Step.PICK)
	blocker.apps = 2
	assert_eq(AppBlockStatus.step(), AppBlockStatus.Step.PERMISSION)
	blocker.granted = true
	assert_eq(AppBlockStatus.step(), AppBlockStatus.Step.CHOOSE)
	GameState.set_setting("app_limit_min", 30)
	assert_eq(AppBlockStatus.step(), AppBlockStatus.Step.READY)
	assert_eq(AppBlockStatus.summary(), UIKit.fmt("app_block.limit_status", [12, 30]))


func test_options_appear_after_choosing_apps() -> void:
	blocker.apps = 0
	var screen := _open_screen()
	assert_false(screen._options.visible)
	blocker.apps = 1
	blocker.selection_changed.emit(1)
	assert_true(screen._options.visible)
	screen.free()


func test_the_reminder_switch_reaches_the_phone() -> void:
	var screen := _open_screen()
	screen._options._set_reminder(true)
	assert_eq(blocker.reminder, AppBlockOptions.REMINDER_MIN)
	screen._options._set_reminder(false)
	assert_eq(blocker.reminder, 0)
	screen.free()


func test_a_limit_chosen_in_an_older_version_stays_visible() -> void:
	assert_true(AppBlockOptions.limit_choices(90).has(90))
	assert_eq(AppBlockOptions.limit_choices(30), AppBlockOptions.LIMITS_MIN)


func _open_screen() -> AppsScreen:
	var screen := AppsScreen.new()
	Platform.get_tree().root.add_child(screen)
	return screen
