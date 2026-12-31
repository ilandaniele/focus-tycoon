extends TestCase

var _screen: ScreenBase


func before_each() -> void:
	MeditationService.finish(false)
	GameState.reset_for_tests("user://test_session_setup/", FakeClock.new())


func after_each() -> void:
	_screen.free()
	FocusService.interrupt()
	MeditationService.finish(false)


func _open(path: String) -> void:
	_screen = load("res://scenes/ui/%s_screen.tscn" % path).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)


func test_meditation_opens_on_the_last_exercise_and_minutes() -> void:
	GameState.set_setting("meditation_id", "mindful")
	GameState.set_setting("meditation_minutes", 10)
	_open("meditation")
	assert_true(_screen._options["mindful"]._details.visible)
	_screen._start()
	assert_eq(MeditationService._exercise["id"], "mindful")
	assert_eq(MeditationService._minutes, 10)


func test_only_the_chosen_exercise_is_open() -> void:
	_open("meditation")
	_screen._options["coherent"].chosen.emit()
	var open: Array = _screen._options.keys().filter(func(id: String) -> bool: return _screen._options[id]._details.visible)
	assert_eq(open, ["coherent"])
	_screen._options["coherent"]._set_minutes(5)
	assert_eq(GameState.settings["meditation_id"], "coherent")
	assert_eq(GameState.settings["meditation_minutes"], 5)


func test_a_pomodoro_sets_minutes_rounds_and_break() -> void:
	_open("focus")
	var setup: FocusSetup = _screen._root.get_child(1)
	var preset: Dictionary = Config.economy["focus"]["pomodoro"][1]
	setup._rounds._apply_pomodoro(preset["id"])
	assert_eq(setup._rounds._pomodoro.selected_id, preset["id"])
	setup._on_start()
	assert_eq(GameState.settings["default_minutes"], int(preset["minutes"]))
	assert_eq(GameState.settings["cycles"], int(preset["cycles"]))
	assert_eq(GameState.settings["break_min"], int(preset["break_min"]))
	assert_true(FocusService.is_active())


func test_the_minutes_stay_inside_the_limits() -> void:
	_open("focus")
	var hero: DurationHero = _screen._root.get_child(1)._hero
	hero.set_minutes(100000)
	assert_eq(hero._minutes, int(Config.economy["focus"]["max_minutes"]))
	assert_true(hero._presets.selected_id == hero._minutes)


func test_the_content_stays_centred_when_a_wide_window_shrinks() -> void:
	var window := SubViewport.new()
	window.size = Vector2i(2133, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(window)
	_screen = load("res://scenes/ui/focus_screen.tscn").instantiate()
	window.add_child(_screen)
	window.size = Vector2i(720, 1280)
	var margins := _screen._root.get_parent() as SideMargins
	assert_eq(margins.get_theme_constant("margin_left"), margins.get_theme_constant("margin_right"))
	assert_eq(margins.get_theme_constant("margin_left"), 24)
	assert_eq(margins.size.x, 720.0)
	window.remove_child(_screen)
	window.free()
