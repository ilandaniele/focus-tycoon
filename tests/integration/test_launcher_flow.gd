extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node
var _launcher: SessionLauncher


func before_each() -> void:
	MeditationService.finish(false)
	GameState.reset_for_tests("user://test_launcher_flow/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	Economy.claim_daily_gift()
	_open_main()


func after_each() -> void:
	_main.free()
	FocusService.interrupt()
	MeditationService.finish(false)


func _open_main() -> void:
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_launcher = _main.get_node("UI/HUD").launcher


func _touch(control: Control) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for frame in 2:
		await tree.process_frame
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_transform_with_canvas() * (control.size / 2.0)
		event.global_position = event.position
		event.pressed = is_down
		tree.root.push_input(event, true)


func test_a_tile_opens_its_card_and_back_returns_to_the_tiles() -> void:
	for mode in SessionModes.ALL:
		_launcher.choose(mode)
		assert_eq(_launcher._card.mode, mode)
		assert_false(_launcher._tiles.visible)
		assert_true(_main.go_back())
		assert_true(_launcher._card == null)
		assert_true(_launcher._tiles.visible)
	assert_false(_main.go_back())


func test_the_apps_tile_opens_its_own_screen() -> void:
	var tile: AppsTile = _launcher._tiles.get_child(1)
	tile.pressed.emit()
	assert_true(_main._screen is AppsScreen)
	assert_true(_main.go_back())
	assert_true(_main._screen == null)


func test_the_apps_tile_can_be_put_away_until_the_app_opens_again() -> void:
	var tile: AppsTile = _launcher._apps
	await _touch(tile._close)
	await (Engine.get_main_loop() as SceneTree).create_timer(AppsTile.LEAVE_SECONDS * 2.0).timeout
	assert_false(tile.visible)
	assert_true(_main._screen == null, "closing it does not open its screen")
	_main.get_node("UI/HUD")._build()
	_launcher = _main.get_node("UI/HUD").launcher
	assert_false(_launcher._apps.visible, "a new language keeps it away")
	_launcher.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(_launcher._apps.visible)
	_launcher._show_apps(false)
	_main.free()
	_open_main()
	assert_true(_launcher._apps.visible)


func test_focus_starts_with_the_minutes_chosen_on_the_card() -> void:
	_launcher.choose(SessionModes.FOCUS)
	_launcher._card._set_minutes(45)
	_launcher._card.start_requested.emit()
	assert_true(FocusService.is_active())
	assert_eq(FocusService.remaining_s(), 45 * 60)
	assert_true(_main._screen is FocusScreen)


func test_meditation_starts_the_last_exercise() -> void:
	GameState.set_setting("meditation_id", "mindful")
	GameState.set_setting("meditation_minutes", 3)
	_launcher.choose(SessionModes.MEDITATION)
	_launcher._card._set_minutes(5)
	_launcher._card.start_requested.emit()
	assert_eq(MeditationService._exercise["id"], "mindful")
	assert_eq(MeditationService._minutes, 5)


func test_a_running_session_opens_directly() -> void:
	FocusService.start(25, "study")
	_launcher.choose(SessionModes.FOCUS)
	assert_true(_launcher._card == null)
	assert_true(_main._screen is FocusScreen)


func test_the_tutorial_and_open_sheets_hide_the_tiles() -> void:
	_launcher.set_hidden("a", true)
	_launcher.set_hidden("b", true)
	_launcher.set_hidden("a", false)
	assert_false(_launcher.visible)
	_launcher.set_hidden("b", false)
	assert_true(_launcher.visible)
	_main.free()
	GameState.progress["tutorial_done"] = false
	_open_main()
	assert_false(_launcher.visible)


func test_meditation_is_locked_while_a_focus_session_runs() -> void:
	var tile: SessionTile = _launcher._sessions.get_child(1)
	assert_true(tile.material == null)
	FocusService.start(25, "study")
	assert_true(tile.material != null, "it turns grey")
	tile.pressed.emit()
	var dialog := ModalDialog.topmost(_main.get_tree())
	assert_true(dialog != null, "a touch explains why")
	dialog.close()
	assert_true(_launcher._card == null)
	FocusService.interrupt()
	assert_true(tile.material == null)
