class_name Hud
extends Control

signal open_requested(screen_name: String)
signal photo_requested

const NAV_ITEMS: Array[Dictionary] = [
	{"id": "meditation", "key": "hud.meditate", "icon": "meditate"},
	{"id": "build", "key": "hud.build", "icon": "build"},
	{"id": "focus", "key": "hud.focus", "icon": "focus"},
	{"id": "stats", "key": "hud.stats", "icon": "stats"},
	{"id": "profile", "key": "hud.profile", "icon": "profile"},
]
const SHORTCUTS: Array[Dictionary] = [
	{"id": "objectives", "key": "hud.objectives", "icon": "goals"},
	{"id": "rewards", "key": "hud.rewards", "icon": "gift"},
	{"id": "shop", "key": "hud.shop", "icon": "shop"},
]
const FOCUS_SIZE := 160.0
const NAV_HEIGHT := 112.0
const NAV_ICON_SIDE := 56
const FOCUS_ICON_SIDE := 58
const SHORTCUT_ICON_WIDTH := 32

var _world: Variant = null
var _coins: PanelContainer
var _nature: PanelContainer
var _level: Label
var _xp: ProgressBar
var _objectives: ObjectivesCard
var _nav: HBoxContainer
var _placement: PlacementBar
var _buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	I18n.locale_changed.connect(_build)
	Economy.resources_changed.connect(_on_resources_changed)
	Economy.objectives_changed.connect(_refresh_shortcuts)
	Economy.level_up.connect(_on_level_up)
	FocusService.started.connect(_refresh_focus_button)
	FocusService.ticked.connect(_on_ticked)
	FocusService.phase_changed.connect(_on_phase_changed)
	FocusService.focus_finished.connect(_on_focus_finished)


func bind_world(world: Variant) -> void:
	_world = world
	world.placement_changed.connect(_on_placement_changed)


func button_for(id: String) -> Control:
	return _buttons.get(id)


func go_back() -> bool:
	if _placement.visible:
		_on_cancel_placement()
	elif _objectives.visible:
		_objectives.toggle()
	else:
		return false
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
	_refresh_focus_button()
	_refresh_shortcuts()


func _build_top() -> VBoxContainer:
	var column := UIKit.vbox(10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := UIKit.card(column)
	var row := UIKit.hbox(10)
	bar.add_child(row)
	_coins = UIKit.resource_pill("coins", 0)
	_nature = UIKit.resource_pill("nature", 0)
	_level = UIKit.label("", "HeaderLabel")
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for node: Control in [_coins, _nature, _level, _photo_button()]:
		row.add_child(node)
	_xp = ProgressBar.new()
	_xp.show_percentage = false
	_xp.max_value = 1.0
	_xp.step = 0.001
	_xp.custom_minimum_size = Vector2(0, 14)
	bar.add_child(_xp)
	column.add_child(_build_shortcuts())
	_objectives = ObjectivesCard.new()
	column.add_child(_objectives)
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
	_show_shortcut("rewards", rewards_text, pending > 0)
	_show_shortcut("objectives", ObjectivesCard.summary(), ObjectivesCard.has_claimable())


func _show_shortcut(id: String, text: String, ready: bool) -> void:
	var button: Button = _buttons[id]
	button.text = text
	button.theme_type_variation = "ShortcutReadyButton" if ready else "ShortcutButton"


func _photo_button() -> Button:
	var button := UIKit.icon_button("camera", UIKit.t("photo.take"), photo_requested.emit)
	_buttons["photo"] = button
	return button


func _build_bottom() -> VBoxContainer:
	var stack := UIKit.vbox(10)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placement = PlacementBar.new()
	_placement.visible = false
	_placement.confirmed.connect(_on_confirm_placement)
	_placement.cancelled.connect(_on_cancel_placement)
	_placement.mirrored.connect(_on_mirror_placement)
	stack.add_child(_placement)
	_nav = UIKit.hbox(10)
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_nav)
	for item in NAV_ITEMS:
		_nav.add_child(_nav_button(item))
	return stack


func _nav_button(item: Dictionary) -> Button:
	var id: String = item["id"]
	var button := UIKit.button(UIKit.t(item["key"]), _on_nav_pressed.bind(id), "NavButton")
	button.icon = UIKit.large_icon(item["icon"], FOCUS_ICON_SIDE if id == "focus" else NAV_ICON_SIDE)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	if id == "focus":
		button.theme_type_variation = "FocusButton"
		button.custom_minimum_size = Vector2(FOCUS_SIZE, FOCUS_SIZE)
	else:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_SHRINK_END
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


func _refresh_focus_button() -> void:
	var button: Button = _buttons["focus"]
	button.text = UIKit.mmss(FocusService.remaining_s()) if FocusService.is_active() else UIKit.t("hud.focus")


func _on_ticked(_remaining_s: int) -> void:
	_refresh_focus_button()


func _on_phase_changed(_state: int) -> void:
	_refresh_focus_button()


func _on_focus_finished(_record: Dictionary, _reward: Dictionary) -> void:
	_refresh_focus_button()


func _on_placement_changed(active: bool, valid: bool) -> void:
	_nav.visible = not active
	_placement.visible = active
	_placement.show_buttons(not _world.is_shaping())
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
