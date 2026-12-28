class_name CatalogCard
extends RefCounted

const PICTURE_SIDE := 168.0
const MIN_WIDTH := 300.0
const MIN_COLUMNS := 2
const LOCKED_ALPHA := 0.45


static func grid(parent: Node) -> GridContainer:
	var cards := GridContainer.new()
	cards.columns = MIN_COLUMNS
	cards.resized.connect(func() -> void: cards.columns = maxi(MIN_COLUMNS, floori(cards.size.x / MIN_WIDTH)))
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for gap in ["h_separation", "v_separation"]:
		cards.add_theme_constant_override(gap, 14)
	parent.add_child(cards)
	return cards


static func add(parent: Node, title: String, detail: String, cost: Dictionary, unlock_level: int, action: Callable, preview: Texture2D, blocked_reason: String = "") -> void:
	var reason := _reason(cost, unlock_level, blocked_reason)
	var frame := MarginContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(frame)
	var body := UIKit.card(frame)
	body.add_theme_constant_override("separation", 4)
	var picture := UIKit.picture(preview, PICTURE_SIDE)
	body.add_child(picture)
	body.add_child(_centered(UIKit.label(title, "HeaderLabel", true)))
	var price := UIKit.cost_row(cost)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(price)
	for line: String in [detail, reason]:
		if line != "":
			body.add_child(_centered(UIKit.label(line, "MutedLabel", true)))
	if reason == "":
		frame.add_child(_tap_area(frame, title, action))
	else:
		picture.modulate.a = LOCKED_ALPHA


static func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func _tap_area(frame: Control, title: String, action: Callable) -> Button:
	var area := Button.new()
	area.theme_type_variation = "CardTapArea"
	area.tooltip_text = title
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	area.pressed.connect(action)
	UIKit.add_press_feedback(area, frame)
	return area


static func _reason(cost: Dictionary, unlock_level: int, blocked_reason: String) -> String:
	if Economy.level() < unlock_level:
		return UIKit.fmt("build.locked_level", [unlock_level])
	if blocked_reason != "":
		return blocked_reason
	if not GameState.ledger.can_afford(cost):
		return UIKit.t("error.insufficient_funds")
	return ""
