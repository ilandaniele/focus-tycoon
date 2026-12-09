extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node


func before_each() -> void:
	GameState.reset_for_tests("user://test_photo_flow/", FakeClock.new())
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func after_each() -> void:
	_main.free()


func test_hud_offers_photo_button() -> void:
	var hud: Hud = _main.get_node("UI/HUD")
	assert_true(hud.button_for("photo") != null)


func test_photo_without_premium_explains_and_keeps_ui() -> void:
	var hud: Hud = _main.get_node("UI/HUD")
	var toasts: Toasts = _main.get_node("UI/Toasts")
	var before := toasts.get_child_count()
	hud.photo_requested.emit()
	assert_true((_main.get_node("UI") as CanvasLayer).visible)
	assert_eq(toasts.get_child_count(), before + 1)
