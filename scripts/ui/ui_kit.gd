class_name UIKit
extends RefCounted

const GROUPED_FROM := 10000
const THOUSANDS_MARKS := {"de": ".", "es": "\u00a0", "fr": "\u00a0"}
const ICON_SIZE := 40.0
const FADE_SECONDS := 0.15
const PRESS_SCALE := 0.97
const PRESS_SECONDS := 0.12
const COUNT_SECONDS := 0.6
const COST_ICON_SIZE := 28.0


static func t(key: String) -> String:
	return TranslationServer.translate(key)


static func fmt(key: String, args: Array) -> String:
	return TranslationServer.translate(key) % args


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func vbox(separation: int = 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hbox(separation: int = 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func spacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func label(text: String, variation: String = "", wrap: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.theme_type_variation = variation
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func section_title(text: String) -> Label:
	return label(text, "HeaderLabel", true)


static func button(text: String, on_press: Callable, variation: String = "") -> Button:
	var node := Button.new()
	node.text = text
	node.theme_type_variation = variation
	node.custom_minimum_size = Vector2(ThemeFactory.MIN_TOUCH, ThemeFactory.MIN_TOUCH)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.pressed.connect(on_press)
	node.ready.connect(_wrap_full_width.bind(node))
	add_press_feedback(node)
	return node


static func _wrap_full_width(node: Button) -> void:
	if node.get_parent() is VBoxContainer:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func icon_button(icon_name: String, hint: String, on_press: Callable) -> Button:
	var node := button("", on_press, "SecondaryButton")
	node.icon = icon(icon_name)
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.tooltip_text = hint
	return node


static func add_press_feedback(node: BaseButton, target: Control = node) -> void:
	target.resized.connect(func() -> void: target.pivot_offset = target.size / 2.0)
	node.button_down.connect(_tween_scale.bind(target, PRESS_SCALE))
	node.button_up.connect(_tween_scale.bind(target, 1.0))


static func _tween_scale(node: Control, target: float) -> void:
	if reduce_motion():
		return
	if node.has_meta("press_tween"):
		var running: Tween = node.get_meta("press_tween")
		if running != null and running.is_valid():
			running.kill()
	var tween := node.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(node, "scale", Vector2.ONE * target, PRESS_SECONDS)
	node.set_meta("press_tween", tween)


static func primary_button(text: String, on_press: Callable) -> Button:
	return button(text, on_press, "PrimaryButton")


static func secondary_button(text: String, on_press: Callable) -> Button:
	return button(text, on_press, "SecondaryButton")


static func card(parent: Node, variation: String = "CardPanel") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = variation
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	var body := vbox(10)
	panel.add_child(body)
	return body


static func chips(options: Array, initial: Variant, on_select: Callable, variation: String = "ChipButton", fill: bool = false) -> ChipGroup:
	var group := ChipGroup.new().setup(options, initial, variation, fill)
	group.selected.connect(on_select)
	return group


static func segmented(options: Array, initial: Variant, on_select: Callable) -> PanelContainer:
	var track := PanelContainer.new()
	track.theme_type_variation = "SegmentTrack"
	track.add_child(chips(options, initial, on_select, "SegmentButton", true))
	return track


static func screen_header(title: String, on_back: Callable, tone: String = "") -> MarginContainer:
	var header := MarginContainer.new()
	var title_label := label(title, SessionTheme.variation(tone, "Title"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title_label)
	var back_row := hbox(0)
	back_row.add_child(button(t("ui.back"), on_back, SessionTheme.variation(tone, "Chip")))
	header.add_child(back_row)
	return header


static func scroll_body(parent: Node) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	return scroll


static func icon(name: String) -> Texture2D:
	return ArtRegistry.get_texture("ui/icon_" + name)


static func white_icon(name: String) -> Texture2D:
	var image := icon(name).get_image()
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x, y, Color(Color.WHITE, image.get_pixel(x, y).a))
	return ImageTexture.create_from_image(image)


static func large_icon(name: String, side: int) -> Texture2D:
	var texture := ImageTexture.create_from_image(icon(name).get_image())
	texture.set_size_override(Vector2i(side, side))
	return texture


static func icon_rect(name: String, side: float = ICON_SIZE) -> TextureRect:
	return picture(icon(name), side)


static func picture(texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	return rect


static func gap_bar(value: float, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = value
	bar.custom_minimum_size = Vector2(0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


## Groups thousands the way each language does, from five digits on.
static func number(value: int) -> String:
	if absi(value) < GROUPED_FROM:
		return str(value)
	var mark: String = THOUSANDS_MARKS.get(I18n.locale(), ",")
	return "%d%s%03d" % [value / 1000, mark, absi(value) % 1000] if absi(value) < 1000000 \
		else "%d%s%03d%s%03d" % [value / 1000000, mark, absi(value) / 1000 % 1000, mark, absi(value) % 1000]


static func resource_pill(kind: String, value: int) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.theme_type_variation = "PillPanel"
	var row := hbox(8)
	row.add_child(icon_rect(kind, 32.0))
	var amount := label(number(value))
	amount.name = "Value"
	row.add_child(amount)
	pill.add_child(row)
	return pill


static func set_pill_value(pill: PanelContainer, value: int) -> void:
	var amount := pill.find_child("Value", true, false) as Label
	var previous: int = pill.get_meta("value", value)
	pill.set_meta("value", value)
	if value == previous or reduce_motion() or not pill.is_visible_in_tree():
		amount.text = number(value)
		return
	count_up(amount, previous, value, number)
	if value > previous:
		Juice.bump(pill)
		Juice.float_gain(pill, value - previous)


static func count_up(target: Label, from: int, to: int, show: Callable) -> void:
	if target.has_meta("count_tween"):
		(target.get_meta("count_tween") as Tween).kill()
	var tween := target.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(value: float) -> void: target.text = show.call(roundi(value)), float(from), float(to), COUNT_SECONDS)
	target.set_meta("count_tween", tween)


static func fade_in(item: CanvasItem) -> void:
	item.modulate.a = 0.0
	item.create_tween().tween_property(item, "modulate:a", 1.0, FADE_SECONDS)


static func labeled_slider(text: String, value: float, on_change: Callable) -> VBoxContainer:
	var column := vbox(4)
	column.add_child(label(text))
	var slider := ScrollSafeSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(0, ThemeFactory.MIN_TOUCH)
	slider.value_changed.connect(on_change)
	column.add_child(slider)
	return column


static func switch_row(text: String, value: bool, on_change: Callable) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.theme_type_variation = "Switch"
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.custom_minimum_size = Vector2(0, ThemeFactory.MIN_TOUCH)
	toggle.mouse_filter = Control.MOUSE_FILTER_PASS
	toggle.button_pressed = value
	toggle.toggled.connect(on_change)
	return toggle


static func progress_text(current: int, target: int) -> String:
	return "%d/%d" % [mini(current, target), target]


static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in ["coins", "nature"]:
		var amount: int = cost.get(kind, 0)
		if amount > 0:
			parts.append("%d %s" % [amount, t("ui.res." + kind)])
	return " + ".join(parts) if not parts.is_empty() else t("ui.free")


static func cost_row(cost: Dictionary) -> HBoxContainer:
	var row := hbox(6)
	for kind: String in ["coins", "nature"]:
		var amount: int = cost.get(kind, 0)
		if amount > 0:
			row.add_child(icon_rect(kind, COST_ICON_SIZE))
			row.add_child(label(str(amount)))
	if row.get_child_count() == 0:
		row.add_child(label(t("ui.free"), "MutedLabel"))
	return row


static func mmss(seconds: int) -> String:
	var total := maxi(seconds, 0)
	return "%02d:%02d" % [floori(total / 60.0), total % 60]


static func toast(from: Node, text: String) -> void:
	from.get_tree().call_group("toasts", "push", text)


static func toast_error(from: Node, code: String) -> void:
	toast(from, t("error." + code))


static func reduce_motion() -> bool:
	return GameState.settings.get("reduce_motion", false)
