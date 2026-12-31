extends TestCase

const MAIN_SCENE := preload("res://scenes/main.tscn")

var _main: Node
var _world: ParkWorld


func before_each() -> void:
	GameState.reset_for_tests("user://test_build_tray/", FakeClock.new())
	GameState.progress["tutorial_done"] = true
	Economy.grant("t", {"coins": 1000, "nature": 100}, "t")
	_main = MAIN_SCENE.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_main)
	_world = _main.get_node("ParkWorld")


func after_each() -> void:
	_main.free()


func _screen_point(cell: Vector2i) -> Vector2:
	return _world.get_canvas_transform() * _world._ground.map_to_local(cell)


func _drop(at: Vector2) -> void:
	_world._carry._drop(at)


func test_the_park_stays_in_view_behind_the_tray() -> void:
	_main.open_screen("build")
	assert_true(_world.visible)
	assert_false(_main.get_node("UI/HUD")._nav.visible)
	_main.close_screen()
	assert_true(_main.get_node("UI/HUD")._nav.visible)


func test_dragging_a_card_up_carries_the_item_and_dropping_builds_it() -> void:
	_main.open_screen("build")
	var tray: BuildCatalog = _main._screen
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.global_position = Vector2(300, 900)
	tray._on_card_input(press, "item", "tree_oak")
	var sideways := InputEventMouseMotion.new()
	sideways.button_mask = MOUSE_BUTTON_MASK_LEFT
	sideways.global_position = Vector2(200, 880)
	tray._on_card_input(sideways, "item", "tree_oak")
	assert_false(_world.is_placing(), "sideways scrolls the row")
	var up := sideways.duplicate()
	up.global_position = Vector2(350, 860)
	tray._on_card_input(up, "item", "tree_oak")
	assert_true(_world._carry.is_active())
	_drop(_screen_point(Vector2i(15, 15)))
	assert_eq(GameState.park.objects.size(), 1)
	assert_eq(GameState.park.objects.values()[0]["cell"], Vector2i(15, 15))
	assert_true(_main._screen is BuildCatalog, "ready for the next one")


func test_dropping_on_a_bad_place_keeps_the_item_in_hand() -> void:
	ParkService.buy_and_place("tree_oak", Vector2i(15, 15))
	_main.open_screen("build")
	_main._begin_carry("item", "bench", Vector2(300, 500))
	_drop(_screen_point(Vector2i(15, 15)))
	assert_eq(GameState.park.objects.size(), 1)
	assert_true(_world.is_placing())
	assert_true(_main._screen == null)


func test_dropping_an_animal_on_its_enclosure_adopts_it() -> void:
	ParkService.buy_and_place("enclosure_meadow", Vector2i(14, 14))
	_main.open_screen("build")
	_main._begin_carry("species", "rabbit", Vector2(300, 500))
	_drop(_screen_point(Vector2i(15, 15)))
	assert_eq(GameState.park.animals.size(), 1)


func test_an_animal_without_home_leads_to_its_enclosure() -> void:
	_main.open_screen("build")
	var tray: BuildCatalog = _main._screen
	tray.show_item("rabbit")
	(tray.card_for("rabbit").get_child(-1) as Button).pressed.emit()
	assert_eq(tray.place["category"], "enclosure")
	assert_true(tray.card_for("enclosure_meadow") != null)


func test_what_can_be_built_now_comes_first() -> void:
	_main.open_screen("build")
	var tray: BuildCatalog = _main._screen
	var ranks := tray._build_entries().map(CatalogCard.rank)
	ranks.sort()
	var shown: Array = tray.card_for("tree_oak").get_parent().get_children()
	assert_eq(shown.size(), ranks.size())
	assert_true(shown.find(tray.card_for("tree_oak")) < shown.find(tray.card_for("tree_cherry")))


func test_the_prize_asks_for_the_enclosure_before_its_animal() -> void:
	assert_eq(ParkService.next_prize()["id"], "enclosure_meadow")
	ParkService.buy_and_place("enclosure_meadow", Vector2i(14, 14))
	assert_eq(ParkService.next_prize()["id"], "rabbit")


func test_the_chest_pays_the_session_and_then_lets_you_continue() -> void:
	var record := {"id": "x", "status": "completed", "effective_min": 25.0, "ended_at": GameState.now(), "mode": "study"}
	GameState.add_focus_session(record)
	var dialog := SummaryDialog.show_entries(_main, [{"kind": "focus", "record": record, "reward": {"coins": 60, "nature": 2, "xp": 25}}])
	var chest: RewardChest = dialog.body.find_children("*", "RewardChest", true, false)[0]
	GameState.settings["reduce_motion"] = true
	assert_true(Economy.has_surprise())
	chest.open()
	assert_false(Economy.has_surprise())
	assert_true((dialog.body.get_child(-1) as Button).visible)
	dialog.close()
