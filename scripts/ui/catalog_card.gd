class_name CatalogCard
extends RefCounted

const PICTURE_SIDE := 132.0
const WIDTH := 208.0
const LOCK_SIDE := 44.0
const BAR_HEIGHT := 12.0
const BLOCKED_ALPHA := 0.55
const SILHOUETTE := Color(0.25, 0.19, 0.36, 0.55)


static func row(parent: Node) -> HBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	parent.add_child(scroll)
	var cards := UIKit.hbox(12)
	scroll.add_child(cards)
	return cards


## Entry: title, detail, cost, unlock_level, picture, action, and optionally blocked (a reason) with a detour (where a tap leads instead).
static func add(parent: Node, entry: Dictionary) -> Control:
	var frame := MarginContainer.new()
	frame.custom_minimum_size.x = WIDTH
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(frame)
	var body := UIKit.card(frame)
	body.add_theme_constant_override("separation", 4)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var picture := UIKit.picture(entry["picture"], PICTURE_SIDE)
	body.add_child(picture)
	body.add_child(_centered(UIKit.label(entry["title"], "HeaderLabel", true)))
	var price := UIKit.cost_row(entry["cost"])
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(price)
	if entry["detail"] != "":
		body.add_child(_centered(UIKit.label(entry["detail"], "MutedLabel", true)))
	_add_state(body, picture, entry)
	if is_available(entry) or entry.has("detour"):
		frame.add_child(tap_area(frame, entry["title"], entry["action"] if is_available(entry) else entry["detour"]))
	return frame


static func is_available(entry: Dictionary) -> bool:
	return rank(entry) == 0


static func rank(entry: Dictionary) -> int:
	if Economy.level() < int(entry["unlock_level"]):
		return 2 + int(entry["unlock_level"])
	if entry.get("blocked", "") != "":
		return 2
	return 0 if GameState.ledger.can_afford(entry["cost"]) else 1


static func tap_area(frame: Control, title: String, action: Callable) -> Button:
	var area := Button.new()
	area.theme_type_variation = "CardTapArea"
	area.tooltip_text = title
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	area.pressed.connect(action)
	UIKit.add_press_feedback(area, frame)
	return area


static func _add_state(body: VBoxContainer, picture: TextureRect, entry: Dictionary) -> void:
	var level := int(entry["unlock_level"])
	if Economy.level() < level:
		picture.self_modulate = SILHOUETTE
		_add_lock(picture)
		var needed := float(Config.economy["levels"]["xp_thresholds"][level - 1])
		_add_gap(body, Economy.balance("xp") / needed, UIKit.fmt("hud.level", [level]))
	elif entry.get("blocked", "") != "":
		picture.modulate.a = BLOCKED_ALPHA
		body.add_child(_centered(UIKit.label(entry["blocked"], "MutedLabel", true)))
	elif not is_available(entry):
		var balances: Dictionary = GameState.ledger.balances
		var gaps := NextAnimal.missing(entry["cost"], balances)
		_add_gap(body, NextAnimal.progress(entry["cost"], balances), UIKit.fmt("build.short", [NextAnimal.minutes_left(Config.economy, gaps)]))


static func _add_gap(body: VBoxContainer, progress: float, text: String) -> void:
	body.add_child(UIKit.gap_bar(progress, BAR_HEIGHT))
	body.add_child(_centered(UIKit.label(text, "MutedLabel", true)))


static func _add_lock(picture: TextureRect) -> void:
	var lock := UIKit.icon_rect("lock", LOCK_SIDE)
	lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lock.self_modulate = ThemeFactory.CREAM
	picture.add_child(lock)


static func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
