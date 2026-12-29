extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node


func before_each() -> void:
	GameState.reset_for_tests("user://test_tutorial_flow/", FakeClock.new())
	GameState.progress["tutorial_step"] = 2
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func after_each() -> void:
	_main.free()


func test_highlight_resumes_after_closing_build_screen() -> void:
	var hud: Hud = _main.get_node("UI/HUD")
	var tutorial: TutorialOverlay = _main.get_node("UI/TutorialOverlay")
	hud.open_requested.emit("build")
	_main.close_screen()
	assert_true(tutorial.is_processing(), "highlight must keep pulsing once the HUD is back")


func test_card_only_shows_over_the_park_and_the_build_catalog() -> void:
	var tutorial: TutorialOverlay = _main.get_node("UI/TutorialOverlay")
	assert_true(tutorial.is_card_visible())
	_main.open_screen("shop")
	assert_false(tutorial.is_card_visible())
	_main.open_screen("build")
	assert_true(tutorial.is_card_visible())
	_main.open_screen("profile")
	I18n.locale_changed.emit()
	assert_false(tutorial.is_card_visible(), "changing language must not bring the card back")
	_main.close_screen()
	assert_true(tutorial.is_card_visible())
