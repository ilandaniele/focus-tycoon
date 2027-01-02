extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node
var _hud: Hud


func before_each() -> void:
	GameState.reset_for_tests("user://test_roaming_flow/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	Economy.claim_daily_gift()
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_hud = _main.get_node("UI/HUD")


func after_each() -> void:
	_main.free()


func _wait(seconds: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout


func test_roaming_clears_the_park_and_the_cards_come_back() -> void:
	_main.get_node("ParkWorld").roamed.emit()
	await _wait(Hud.ROAM_HIDE_S + 0.15)
	assert_near(_hud.launcher.modulate.a, 0.0, 0.01)
	assert_eq(_hud.launcher.get_mouse_filter_with_override(), Control.MOUSE_FILTER_IGNORE)
	await _wait(Hud.ROAM_REST_S + Hud.ROAM_SHOW_S + 0.15)
	assert_near(_hud.launcher.modulate.a, 1.0, 0.01)


func test_an_open_card_stays_while_roaming() -> void:
	_hud.launcher.choose(SessionModes.FOCUS)
	_main.get_node("ParkWorld").roamed.emit()
	await _wait(Hud.ROAM_HIDE_S + 0.15)
	assert_eq(_hud.launcher.modulate.a, 1.0)


func test_big_numbers_are_grouped_for_each_language() -> void:
	var expected := {"en": "86,055", "de": "86.055", "es": "86\u00a0055", "fr": "86\u00a0055"}
	for code: String in expected:
		I18n.set_locale(code)
		assert_eq(UIKit.number(86055), expected[code])
		assert_eq(UIKit.number(9999), "9999")
	I18n.set_locale("en")
	assert_eq(UIKit.number(1002003), "1,002,003")
