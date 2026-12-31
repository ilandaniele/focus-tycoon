extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node


func before_each() -> void:
	MeditationService.finish(false)
	GameState.reset_for_tests("user://test_back_flow/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func after_each() -> void:
	_main.free()


func _dialog() -> ModalDialog:
	return ModalDialog.topmost(Engine.get_main_loop() as SceneTree)


func test_back_on_the_park_is_left_to_the_system() -> void:
	assert_false(_main.go_back())


func test_back_closes_the_dialog_before_the_screen() -> void:
	_main.open_screen("profile")
	ModalDialog.open(_main._screen, "x")
	assert_true(_main.go_back())
	assert_true(_dialog() == null)
	assert_true(_main._screen != null)
	assert_true(_main.go_back())
	assert_true(_main._screen == null)


func test_back_cancels_a_placement() -> void:
	_main.get_node("ParkWorld").begin_placement("tree_oak")
	assert_true(_main.get_node("UI/HUD")._placement.visible)
	assert_true(_main.go_back())
	assert_false(_main.get_node("UI/HUD")._placement.visible)


func test_drawing_an_enclosure_needs_no_confirm_button() -> void:
	GameState.ledger.balances["coins"] = 5000
	var world: ParkWorld = _main.get_node("ParkWorld")
	var bar: PlacementBar = _main.get_node("UI/HUD")._placement
	world.begin_draw("enclosure_meadow")
	assert_true(bar._cancel.is_visible_in_tree())
	assert_false(bar._confirm.is_visible_in_tree())
	assert_true(_main.go_back())
	assert_false(world.is_drawing())


func test_a_tap_on_empty_ground_closes_the_sheet() -> void:
	GameState.ledger.balances["coins"] = 5000
	var uid: String = ParkService.buy_and_place("enclosure_meadow", Vector2i(12, 12), false)["uid"]
	_main._on_object_tapped(uid, "")
	assert_true(is_instance_valid(_main._sheet))
	_main.get_node("ParkWorld").nothing_tapped.emit()
	assert_true(_main._sheet == null)


func test_a_tap_on_a_catalog_card_chooses_it() -> void:
	Economy.grant("t", {"coins": 500}, "t")
	_main.open_screen("build")
	var chosen: Array = []
	_main._screen.placement_requested.connect(func(item_id: String) -> void: chosen.append(item_id))
	var areas: Array = _main._screen.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.theme_type_variation == "CardTapArea")
	areas[0].pressed.emit()
	assert_eq(chosen.size(), 1)


func test_back_closes_the_goals_card() -> void:
	_main.get_node("UI/HUD")._on_nav_pressed("objectives")
	assert_true(_main.go_back())
	assert_false(_main.go_back())


func test_back_asks_before_ending_a_meditation() -> void:
	_main.open_screen("meditation")
	_main._screen._select("box")
	_main._screen._start()
	_main.go_back()
	assert_true(_dialog() != null)
	assert_eq(GameState.meditation_sessions.size(), 0)
	_main.go_back()
	assert_true(_dialog() == null)
	assert_true(_main._screen != null, "keeps meditating after dismissing the question")
	_main._screen._run._end(false)
	assert_eq(GameState.meditation_sessions.size(), 1)
	assert_true(_main._screen == null)


func test_android_sends_every_back_press_twice_and_only_one_counts() -> void:
	_main.open_screen("profile")
	ModalDialog.open(_main._screen, "x")
	for repeat in 2:
		_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(_dialog() == null)
	assert_true(_main._screen != null)
