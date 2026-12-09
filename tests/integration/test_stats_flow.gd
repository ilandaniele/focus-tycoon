extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node


func before_each() -> void:
	GameState.reset_for_tests("user://test_stats_flow/", FakeClock.new())
	var ended_at := GameState.now()
	GameState.focus_sessions.append({"id": "s", "mode": "study", "planned_min": 25, "effective_min": 25.0,
		"status": "completed", "started_at": ended_at - 1500, "ended_at": ended_at, "cycle": 1})
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)


func after_each() -> void:
	_main.free()


func test_stats_pro_is_locked_without_premium() -> void:
	var texts := _open_stats_texts()
	assert_true(texts.has(UIKit.t("stats_pro.locked")))
	assert_false(texts.has(UIKit.t("stats_pro.last_30_days")))


func test_stats_pro_shows_records_with_premium() -> void:
	GameState.progress["entitlements"].append("premium")
	var texts := _open_stats_texts()
	assert_false(texts.has(UIKit.t("stats_pro.locked")))
	assert_true(texts.has(UIKit.t("stats_pro.last_30_days")))
	assert_true(texts.has(UIKit.fmt("stats_pro.longest", [25])))


func _open_stats_texts() -> Array[String]:
	_main.open_screen("stats")
	var texts: Array[String] = []
	for node in _main.get_node("UI/ScreenHost").find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	return texts
