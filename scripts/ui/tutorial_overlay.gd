class_name TutorialOverlay
extends Control

const WELCOME := "welcome"
const PRACTICE := "practice"
const GOALS: Array[String] = ["tree_oak", "enclosure_meadow", "rabbit"]
const DIM := Color(0.15, 0.13, 0.1, 0.55)
const TARGET_MARGIN := 8.0
const CARD_GAP := 14.0
const FINGER_RADIUS := 26.0
const DRAG_LENGTH := 340.0
const DRAG_SECONDS := 1.6
const TAP_TRAVEL := 16.0
const PULSE_MS := 250.0

var _hud: Hud
var _world: ParkWorld
var _screen: ScreenBase
var _screen_name := ""
var _card: PanelContainer
var _shown_text := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)
	I18n.locale_changed.connect(func() -> void: _shown_text = "")


func bind(hud: Hud, world: ParkWorld) -> void:
	_hud = hud
	_world = world
	FocusService.focus_finished.connect(_on_focus_finished)


func start_if_needed() -> void:
	if GameState.progress["tutorial_done"]:
		return
	visible = true
	_hud.set_quiet("tutorial", true)
	set_process(true)
	refresh()


func show_over(screen_name: String, screen: ScreenBase = null) -> void:
	_screen_name = screen_name
	_screen = screen
	if visible and _screen is BuildCatalog and step() in GOALS:
		_screen.show_item(step())
	refresh()


## Reads the step from the park itself, so closing the app never loses or repeats one.
func step() -> String:
	if not GameState.ledger.has_key("starter_grant"):
		return WELCOME
	var park := GameState.park
	var placed := park.objects.values().map(func(entry: Dictionary) -> String: return entry["item_id"])
	for goal in GOALS:
		if not (placed.has(goal) if Config.catalog.has(goal) else not park.animals.is_empty()):
			return goal
	return PRACTICE


func is_card_visible() -> bool:
	return _card != null and _card.is_visible_in_tree()


func refresh() -> void:
	if not visible:
		return
	var text := _text()
	if text != _shown_text:
		_shown_text = text
		_render(text)
	if _card != null:
		_card.position.y = _hud.wallet_bottom() + CARD_GAP
	queue_redraw()


func _process(_delta: float) -> void:
	refresh()


func _has_point(point: Vector2) -> bool:
	if _text() == "" or _is_placing():
		return false
	var target := _target()
	return target == null or not target.get_global_rect().has_point(point + global_position)


func _is_placing() -> bool:
	return _world.is_placing()


func _is_in_tray() -> bool:
	return _screen is BuildCatalog


func _text() -> String:
	if _screen_name != "" and not _is_in_tray():
		return ""
	var current := step()
	if current == WELCOME:
		return UIKit.t("tut.welcome")
	if current == PRACTICE:
		return UIKit.t("tut.practice_running" if FocusService.is_active() else "tut.practice")
	if _is_placing():
		return UIKit.t("tut.drop_animal" if current == GOALS[-1] else "tut.drop")
	return UIKit.t("tut." + current) if _is_in_tray() else UIKit.t("tut.open_build")


func _target() -> Control:
	if _is_placing() or step() not in GOALS:
		return null
	var target: Control = _screen.card_for(step()) if _is_in_tray() else _hud.button_for("build")
	return target if target != null and target.is_visible_in_tree() else null


func _render(text: String) -> void:
	if _card != null:
		_card.queue_free()
		_card = null
	if text == "":
		return
	var current := step()
	if current in GOALS:
		_cover_cost(current)
	_card = PanelContainer.new()
	_card.theme_type_variation = "CardPanel"
	add_child(_card)
	SideMargins.pin_to_top(_card, _hud.wallet_bottom() + CARD_GAP)
	var body := UIKit.vbox(10)
	_card.add_child(body)
	var steps: Array[String] = [WELCOME, GOALS[0], GOALS[1], GOALS[2], PRACTICE]
	body.add_child(UIKit.label(UIKit.fmt("tut.step", [steps.find(current) + 1, steps.size()]), "MutedLabel"))
	body.add_child(UIKit.label(text, "HeaderLabel", true))
	if current == WELCOME:
		body.add_child(UIKit.cost_row(Config.economy["starter_grant"]))
		body.add_child(UIKit.primary_button(UIKit.t("tut.take_gift"), _take_gift))
	elif current == PRACTICE:
		body.add_child(UIKit.primary_button(UIKit.t("tut.practice_see" if FocusService.is_active() else "tut.practice_start"), _open_practice))
	Juice.enter(_card)


func _take_gift() -> void:
	Economy.grant("starter_grant", Config.economy["starter_grant"], "tutorial")
	Juice.celebrate(_card)


## Someone who spent coins before this step can still finish it.
func _cover_cost(goal: String) -> void:
	var cost: Dictionary = (Config.item(goal) if Config.catalog.has(goal) else Config.species[goal])["cost"]
	if not GameState.ledger.can_afford(cost):
		Economy.grant("tutorial:" + goal, NextAnimal.missing(cost, GameState.ledger.balances), "tutorial")


func _open_practice() -> void:
	if not FocusService.is_active():
		FocusService.start_practice()
	_hud.open_requested.emit("focus")


func _on_focus_finished(record: Dictionary, _reward: Dictionary) -> void:
	if visible and step() == PRACTICE and record["status"] == "completed":
		_finish()


func _finish() -> void:
	GameState.progress["tutorial_done"] = true
	GameState.progress["tutorial_played"] = true
	GameState.mark_dirty()
	visible = false
	set_process(false)
	_hud.set_quiet("tutorial", false)


func _draw() -> void:
	if _text() == "" or _is_placing():
		return
	var target := _target()
	if target == null:
		draw_rect(Rect2(-global_position, get_viewport_rect().size), DIM)
		return
	var hole := target.get_global_rect().grow(TARGET_MARGIN)
	hole.position -= global_position
	_draw_around(hole)
	draw_rect(hole, Color(ThemeFactory.SUN, 0.55 + 0.45 * sin(Time.get_ticks_msec() / PULSE_MS)), false, 6.0)
	_draw_finger(hole.get_center())


func _draw_around(hole: Rect2) -> void:
	var screen := Rect2(-global_position, get_viewport_rect().size)
	draw_rect(Rect2(screen.position, Vector2(screen.size.x, hole.position.y - screen.position.y)), DIM)
	draw_rect(Rect2(screen.position.x, hole.end.y, screen.size.x, screen.end.y - hole.end.y), DIM)
	draw_rect(Rect2(screen.position.x, hole.position.y, hole.position.x - screen.position.x, hole.size.y), DIM)
	draw_rect(Rect2(hole.end.x, hole.position.y, screen.end.x - hole.end.x, hole.size.y), DIM)


func _draw_finger(at: Vector2) -> void:
	var along := fmod(Time.get_ticks_msec() / 1000.0, DRAG_SECONDS) / DRAG_SECONDS
	if UIKit.reduce_motion():
		along = 0.0
	var alpha := 1.0
	if _is_in_tray():
		at.y -= DRAG_LENGTH * ease(along, -2.0)
		alpha = 1.0 - smoothstep(0.8, 1.0, along)
	else:
		at.y -= TAP_TRAVEL * absf(sin(along * TAU))
	draw_circle(at, FINGER_RADIUS + 6.0, Color(ThemeFactory.SUN, 0.5 * alpha), true, -1.0, true)
	draw_circle(at, FINGER_RADIUS, Color(ThemeFactory.CREAM, 0.92 * alpha), true, -1.0, true)
