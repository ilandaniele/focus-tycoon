extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _clock: FakeClock
var _main: Node
var _tutorial: TutorialOverlay
var _hud: Hud
var _world: ParkWorld


func before_each() -> void:
	_clock = FakeClock.new()
	GameState.reset_for_tests("user://test_tutorial_flow/", _clock)
	_open()


func after_each() -> void:
	_main.free()
	FocusService.interrupt()


func _open() -> void:
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_tutorial = _main.get_node("UI/TutorialOverlay")
	_hud = _main.get_node("UI/HUD")
	_world = _main.get_node("ParkWorld")


func _settle() -> void:
	for frame in 3:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _place(item_id: String, cell: Vector2i) -> String:
	return ParkService.buy_and_place(item_id, cell)["uid"]


func _reach_practice() -> void:
	_tutorial._take_gift()
	_place("tree_oak", Vector2i(12, 12))
	ParkService.adopt("rabbit", _place("enclosure_meadow", Vector2i(14, 14)))


func test_the_gift_pays_for_every_step_up_to_the_first_chest() -> void:
	assert_eq(_tutorial.step(), TutorialOverlay.WELCOME)
	_tutorial._take_gift()
	assert_eq(_tutorial.step(), "tree_oak")
	_place("tree_oak", Vector2i(12, 12))
	assert_eq(_tutorial.step(), "enclosure_meadow")
	var meadow := _place("enclosure_meadow", Vector2i(14, 14))
	assert_eq(_tutorial.step(), "rabbit")
	assert_true(ParkService.adopt("rabbit", meadow)["ok"])
	assert_eq(_tutorial.step(), TutorialOverlay.PRACTICE)
	_tutorial._open_practice()
	assert_true(_main._screen is FocusScreen)
	var coins := Economy.balance("coins")
	_clock.advance(60)
	FocusService.tick_now()
	assert_true(GameState.progress["tutorial_done"])
	assert_false(_tutorial.visible)
	assert_true(Economy.balance("coins") - coins >= int(Config.economy["practice"]["reward"]["coins"]))
	assert_eq(Economy.level(), 2)
	await _settle()
	assert_eq(_main._dialogs.find_children("*", "RewardChest", true, false).size(), 1, "the chest opens before the new level")


func test_stopping_the_practice_minute_keeps_the_step() -> void:
	_reach_practice()
	_tutorial._open_practice()
	FocusService.interrupt()
	assert_false(GameState.progress["tutorial_done"])
	assert_eq(_tutorial.step(), TutorialOverlay.PRACTICE)


func test_reopening_the_app_resumes_the_same_step() -> void:
	_tutorial._take_gift()
	_place("tree_oak", Vector2i(12, 12))
	_main.free()
	_open()
	assert_true(_tutorial.visible)
	assert_eq(_tutorial.step(), "enclosure_meadow")


func test_only_what_the_step_asks_for_can_be_touched() -> void:
	_tutorial._take_gift()
	await _settle()
	var build := _hud.button_for("build")
	assert_false(_tutorial._has_point(build.get_global_rect().get_center()))
	assert_true(_tutorial._has_point(_hud.button_for("profile").get_global_rect().get_center()))
	assert_false(_hud._extras.visible, "nothing else to open during the tutorial")
	_main.open_screen("build")
	await _settle()
	assert_true(_main._screen.card_for("tree_oak") != null)
	assert_true(_tutorial._has_point(Vector2(5, 5)))
	_main._begin_carry("item", "tree_oak", Vector2(300, 400))
	assert_false(_tutorial._has_point(Vector2(5, 5)), "the park is free while dropping the item")


func test_someone_without_coins_can_still_finish() -> void:
	_tutorial._take_gift()
	Economy.spend("test:waste", {"coins": 290}, "test")
	_tutorial.refresh()
	assert_true(_place("tree_oak", Vector2i(12, 12)) != "")


func test_an_empty_park_that_skipped_the_old_tutorial_sees_the_new_one() -> void:
	GameState.progress["tutorial_done"] = true
	GameState.save_now()
	GameState.load_or_new()
	assert_false(GameState.progress["tutorial_done"])
	GameState.progress["tutorial_done"] = true
	GameState.progress["tutorial_played"] = true
	GameState.save_now()
	GameState.load_or_new()
	assert_true(GameState.progress["tutorial_done"])
