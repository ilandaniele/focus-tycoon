class_name Hud
extends Control

signal open_requested(screen_name: String)
signal start_requested(mode: String)
signal prize_requested(prize: Dictionary)

const NAV_ITEMS: Array[Dictionary] = [
	{"id": "build", "key": "hud.build", "icon": "build"},
	{"id": "rewards", "key": "hud.rewards", "icon": "gift"},
	{"id": "stats", "key": "hud.stats", "icon": "stats"},
	{"id": "profile", "key": "hud.profile", "icon": "profile"},
]
const SHORTCUTS: Array[Dictionary] = [
	{"id": "objectives", "key": "hud.objectives", "icon": "goals"},
	{"id": "shop", "key": "hud.shop", "icon": "shop"},
]
const NAV_HEIGHT := 112.0
const NAV_ICON_SIDE := 56
const SHORTCUT_ICON_WIDTH := 32
const ROAM_REST_S := 0.9
const ROAM_HIDE_S := 0.15
const ROAM_SHOW_S := 0.25

var launcher: SessionLauncher

var _world: Variant = null
var _coins: PanelContainer
var _nature: PanelContainer
var _level: Label
var _xp: ProgressBar
var _objectives: ObjectivesCard
var _prize: NextPrizeCard
var _wallet: Control
var _extras: VBoxContainer
var _quiet: Dictionary = {}
var _nav: PanelContainer
var _placement: PlacementBar
var _buttons: Dictionary = {}
var _roam_rest: Tween
var _roam_fade: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	I18n.locale_changed.connect(_build)
	Economy.resources_changed.connect(_on_resources_changed)
	Economy.objectives_changed.connect(_refresh_shortcuts)
	Economy.level_up.connect(_on_level_up)
	for changed: Signal in [ParkService.object_placed, ParkService.object_removed, ParkService.animal_adopted]:
		changed.connect(func(_uid: String) -> void: _prize.refresh())
	FocusService.started.connect(_refresh_launcher)
	FocusService.ticked.connect(func(_remaining_s: int) -> void: _refresh_launcher())
	FocusService.phase_changed.connect(func(_state: int) -> void: _refresh_launcher())
	FocusService.focus_finished.connect(func(_record: Dictionary, _reward: Dictionary) -> void: _refresh_launcher())


func bind_world(world: Variant) -> void:
	_world = world
	world.placement_changed.connect(_on_placement_changed)
	world.roamed.connect(_on_roamed)


func button_for(id: String) -> Control:
	return _buttons.get(id)


func wallet_bottom() -> float:
	return _wallet.get_global_rect().end.y


## Leaves only what the current task needs on screen, until every reason is lifted.
func set_quiet(reason: String, is_quiet: bool) -> void:
	if is_quiet:
		_quiet[reason] = true
	else:
		_quiet.erase(reason)
	launcher.set_hidden(reason, is_quiet)
	_refresh_quiet()


## Moving around the park takes the cards out of the way until the camera rests.
func _on_roamed() -> void:
	if not _quiet.is_empty() or launcher.has_card() or _objectives.visible:
		return
	if _roam_rest != null and _roam_rest.is_valid():
		_roam_rest.kill()
	else:
		_clear_view(true)
	_roam_rest = create_tween()
	_roam_rest.tween_callback(_clear_view.bind(false)).set_delay(ROAM_REST_S)


func _clear_view(is_clear: bool) -> void:
	if _roam_fade != null:
		_roam_fade.kill()
	_roam_fade = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for cards: Control in [_extras, launcher]:
		cards.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if is_clear else Control.MOUSE_BEHAVIOR_INHERITED
		_roam_fade.tween_property(cards, "modulate:a", 0.0 if is_clear else 1.0, ROAM_HIDE_S if is_clear else ROAM_SHOW_S)


func _refresh_quiet() -> void:
	_extras.visible = _quiet.is_empty()
	_nav.visible = _quiet.keys().all(func(reason: String) -> bool: return reason == "tutorial")


func go_back() -> bool:
	if _placement.visible:
		_on_cancel_placement()
	elif _objectives.visible:
		_objectives.toggle()
	else:
		return launcher.close_card()
	return true


func _build() -> void:
	UIKit.clear(self)
	_buttons.clear()
	var root := UIKit.vbox(0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.add_child(_margined(_build_top(), 24))
	root.add_child(UIKit.spacer())
	root.add_child(_margined(_build_bottom(), 20))
	_on_resources_changed(GameState.ledger.balances)
	_refresh_shortcuts()
	_refresh_quiet()


func _build_top() -> VBoxContainer:
	var column := UIKit.vbox(10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := UIKit.card(column)
	_wallet = bar.get_parent()
	var row := UIKit.hbox(10)
	bar.add_child(row)
	_coins = UIKit.resource_pill("coins", 0)
	_nature = UIKit.resource_pill("nature", 0)
	_level = UIKit.label("", "HeaderLabel")
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for node: Control in [_coins, _nature, _level]:
		row.add_child(node)
	_xp = UIKit.gap_bar(0.0, 14)
	bar.add_child(_xp)
	_extras = UIKit.vbox(10)
	_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_extras)
	_extras.add_child(_build_shortcuts())
	_objectives = ObjectivesCard.new()
	_objectives.claimed.connect(_fly_reward)
	_extras.add_child(_objectives)
	_prize = NextPrizeCard.new()
	_prize.ready_chosen.connect(prize_requested.emit)
	_prize.focus_chosen.connect(func() -> void: launcher.choose(SessionModes.FOCUS))
	_extras.add_child(_prize)
	return column


func _build_shortcuts() -> HBoxContainer:
	var row := UIKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item in SHORTCUTS:
		var button := UIKit.button(UIKit.t(item["key"]), _on_nav_pressed.bind(item["id"]))
		button.clip_text = true
		button.icon = UIKit.icon(item["icon"])
		button.add_theme_constant_override("icon_max_width", SHORTCUT_ICON_WIDTH)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.theme_type_variation = "ShortcutButton"
		_buttons[item["id"]] = button
		row.add_child(button)
	return row


func _refresh_shortcuts() -> void:
	var pending: int = Economy.rewards()["pending"]
	var rewards_text := UIKit.fmt("hud.rewards_ready", [pending]) if pending > 0 else UIKit.t("hud.rewards")
	_show_state("rewards", rewards_text, "NavReadyButton" if pending > 0 else "NavButton")
	_show_state("objectives", ObjectivesCard.summary(), "ShortcutReadyButton" if ObjectivesCard.has_claimable() else "ShortcutButton")
	Juice.beckon(_buttons["objectives"], ObjectivesCard.has_claimable())
	Juice.beckon(_buttons["rewards"], pending > 0)


func _fly_reward(reward: Dictionary) -> void:
	if UIKit.reduce_motion():
		return
	var pills := {"coins": _coins, "nature": _nature}
	for resource: String in pills:
		if reward.has(resource):
			Juice.fly(self, resource, int(reward[resource]), _objectives.get_global_rect().get_center(), pills[resource])


func _show_state(id: String, text: String, variation: String) -> void:
	var button: Button = _buttons[id]
	button.text = text
	button.theme_type_variation = variation


func _build_launcher() -> SessionLauncher:
	var panel := SessionLauncher.new()
	if launcher != null:
		panel.hide_like(launcher)
	panel.start_requested.connect(func(mode: String) -> void:
		panel.close_card()
		start_requested.emit(mode))
	panel.open_requested.connect(open_requested.emit)
	return panel


func _build_bottom() -> VBoxContainer:
	var stack := UIKit.vbox(10)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placement = PlacementBar.new()
	_placement.visible = false
	_placement.confirmed.connect(_on_confirm_placement)
	_placement.cancelled.connect(_on_cancel_placement)
	_placement.mirrored.connect(_on_mirror_placement)
	stack.add_child(_placement)
	launcher = _build_launcher()
	stack.add_child(launcher)
	_nav = PanelContainer.new()
	_nav.theme_type_variation = "NavPanel"
	stack.add_child(_nav)
	var row := UIKit.hbox(4)
	_nav.add_child(row)
	for item in NAV_ITEMS:
		row.add_child(_nav_button(item))
	return stack


func _nav_button(item: Dictionary) -> Button:
	var id: String = item["id"]
	var button := UIKit.button(UIKit.t(item["key"]), _on_nav_pressed.bind(id), "NavButton")
	button.icon = UIKit.large_icon(item["icon"], NAV_ICON_SIDE)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, NAV_HEIGHT)
	button.clip_text = true
	_buttons[id] = button
	return button


func _margined(child: Control, vertical: int) -> MarginContainer:
	var margin := SideMargins.new(SideMargins.PHONE_WIDTH, 16, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, vertical)
	margin.add_child(child)
	return margin


func _on_nav_pressed(id: String) -> void:
	if id == "objectives":
		_objectives.toggle()
	else:
		open_requested.emit(id)


func _on_resources_changed(balances: Dictionary) -> void:
	UIKit.set_pill_value(_coins, int(balances.get("coins", 0)))
	UIKit.set_pill_value(_nature, int(balances.get("nature", 0)))
	_level.text = UIKit.fmt("hud.level", [Economy.level()])
	_xp.value = _xp_fraction(int(balances.get("xp", 0)))
	_prize.refresh()


func _on_level_up(_level_reached: int, _unlocked: Array) -> void:
	_on_resources_changed(GameState.ledger.balances)


func _xp_fraction(xp: int) -> float:
	var thresholds: Array = Config.economy["levels"]["xp_thresholds"]
	var level: int = Economy.level()
	if level >= thresholds.size():
		return 1.0
	var low: int = thresholds[level - 1]
	var high: int = thresholds[level]
	return clampf(float(xp - low) / float(maxi(high - low, 1)), 0.0, 1.0)


func _refresh_launcher() -> void:
	launcher.refresh()


func _on_placement_changed(active: bool, valid: bool) -> void:
	set_quiet("placement", active)
	_placement.visible = active
	_placement.show_confirm(not _world.is_drawing())
	_placement.show_mirror(_world.can_mirror_placement())
	_placement.set_valid(valid, _world.placement_hint(), _world.placement_confirm_key(), _world.placement_cancel_key())


func _on_confirm_placement() -> void:
	var result: Dictionary = _world.confirm_placement()
	if not result.get("ok", false):
		UIKit.toast_error(self, result.get("error", "invalid_cell"))


func _on_mirror_placement() -> void:
	_world.mirror_placement()


func _on_cancel_placement() -> void:
	_world.cancel_placement()
