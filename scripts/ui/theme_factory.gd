class_name ThemeFactory
extends RefCounted

const CREAM := Color("FFFDF8")
const SAND := Color("EEE7F7")
const SAND_DARK := Color("DBCFEE")
const INK := Color("40305C")
const SUN := Color("FFB936")
const LAVENDER := Color("BBA9F2")
const VIOLET := Color("6A58B8")
const DAY_INK := Color("4A2606")
const COIN := Color("E8B64C")
const LEAF := Color("5FAF7A")
const BASE_FONT := 26
const MIN_TOUCH := 56
const RADIUS := 20
const EDGE := 5
const EDGE_SHADE := 0.2
const TILE_RADIUS := 34
const SWITCH_SIZE := Vector2i(84, 48)
const NAV_FONT_RATIO := 0.8
const FONT_PATH := "res://assets/fonts/Nunito.ttf"
const REGULAR_WEIGHT := 600
const BOLD_WEIGHT := 800
const BOLD_TYPES: Array[String] = ["TitleLabel", "HeaderLabel", "BigLabel", "Button"]


static func text_scale() -> float:
	return clampf(float(GameState.settings.get("text_scale", 1.0)), 1.0, 1.5)


static func build() -> Theme:
	var scale := text_scale()
	var theme := Theme.new()
	theme.default_font_size = roundi(BASE_FONT * scale)
	_apply_fonts(theme)
	_style_labels(theme, scale)
	_style_buttons(theme, scale)
	_style_panels(theme)
	_style_progress(theme)
	_style_slider(theme)
	_style_scrollbar(theme)
	_style_text_edit(theme)
	SessionTheme.apply(theme, scale)
	return theme


static func _apply_fonts(theme: Theme) -> void:
	var base: FontFile = load(FONT_PATH)
	theme.default_font = _weighted(base, REGULAR_WEIGHT)
	var bold := _weighted(base, BOLD_WEIGHT)
	for type_name in BOLD_TYPES:
		theme.set_font("font", type_name, bold)


static func _weighted(base: FontFile, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = base
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


static func _box(color: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func _style_labels(theme: Theme, scale: float) -> void:
	theme.set_color("font_color", "Label", INK)
	var variations := {"TitleLabel": 1.4, "HeaderLabel": 1.15, "MutedLabel": 0.85, "ToastLabel": 0.9, "BigLabel": 2.6}
	for type_name: String in variations:
		theme.set_type_variation(type_name, "Label")
		theme.set_font_size("font_size", type_name, roundi(BASE_FONT * float(variations[type_name]) * scale))
	theme.set_color("font_color", "MutedLabel", Color(INK, 0.7))
	theme.set_color("font_color", "ToastLabel", CREAM)


static func _style_buttons(theme: Theme, scale: float) -> void:
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color(INK, 0.5))
	_button_variant(theme, "Button", SAND_DARK, SAND_DARK, RADIUS)
	_button_variant(theme, "NavButton", CREAM, CREAM, RADIUS)
	_button_variant(theme, "ShortcutButton", CREAM, CREAM, RADIUS)
	_button_variant(theme, "ShortcutReadyButton", SUN, SUN, RADIUS)
	_button_variant(theme, "PrimaryButton", SUN, SUN, RADIUS)
	_button_variant(theme, "SecondaryButton", LAVENDER, LAVENDER, RADIUS)
	_button_variant(theme, "ChipButton", SAND_DARK, LAVENDER, RADIUS)
	_button_variant(theme, "NavReadyButton", SUN, SUN, RADIUS)
	for type_name in ["NavButton", "NavReadyButton"]:
		_compact_button(theme, type_name, 4)
		for state in ["normal", "hover"]:
			var flat: StyleBoxFlat = theme.get_stylebox(state, type_name)
			flat.shadow_size = 0
			if type_name == "NavButton":
				flat.border_width_bottom = 0
	for type_name in ["ShortcutButton", "ShortcutReadyButton"]:
		_compact_button(theme, type_name, 12)
	theme.set_color("icon_normal_color", "ChipButton", INK)
	theme.set_color("icon_hover_color", "ChipButton", INK)
	_tile_close_button(theme)
	_segment_button(theme)
	_filter_chip(theme, scale)
	_card_tap_area(theme)
	_switch(theme)


static func _compact_button(theme: Theme, type_name: String, side_margin: int) -> void:
	theme.set_font_size("font_size", type_name, roundi(BASE_FONT * NAV_FONT_RATIO))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBoxFlat = theme.get_stylebox(state, type_name)
		box.content_margin_left = side_margin
		box.content_margin_right = side_margin


static func _tile_close_button(theme: Theme) -> void:
	theme.set_type_variation("TileCloseButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var strength := 0.3 if state in ["pressed", "hover_pressed"] else 0.14
		theme.set_stylebox(state, "TileCloseButton", _box(Color(INK, strength), TILE_RADIUS, 8, 8))
	theme.set_stylebox("focus", "TileCloseButton", StyleBoxEmpty.new())


static func _segment_button(theme: Theme) -> void:
	theme.set_type_variation("SegmentButton", "Button")
	var idle := _box(Color(CREAM, 0.0), RADIUS - 6, 12, 10)
	var active := _button_box(CREAM, RADIUS - 6, 0.0)
	active.border_width_bottom = 0
	active.content_margin_left = 12
	active.content_margin_right = 12
	active.content_margin_top = 10
	active.content_margin_bottom = 10
	for state in ["normal", "hover", "disabled"]:
		theme.set_stylebox(state, "SegmentButton", idle)
	for state in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "SegmentButton", active)
	theme.set_stylebox("focus", "SegmentButton", StyleBoxEmpty.new())
	theme.set_color("font_color", "SegmentButton", Color(INK, 0.6))
	theme.set_color("font_hover_color", "SegmentButton", INK)


static func _filter_chip(theme: Theme, scale: float) -> void:
	theme.set_type_variation("FilterChip", "Button")
	theme.set_font_size("font_size", "FilterChip", roundi(BASE_FONT * 0.85 * scale))
	var idle := _box(Color(CREAM, 0.0), RADIUS, 16, 6)
	idle.set_border_width_all(2)
	idle.border_color = SAND_DARK
	var active := _box(INK, RADIUS, 16, 6)
	active.set_border_width_all(2)
	active.border_color = INK
	for state in ["normal", "hover", "disabled"]:
		theme.set_stylebox(state, "FilterChip", idle)
	for state in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "FilterChip", active)
	theme.set_stylebox("focus", "FilterChip", StyleBoxEmpty.new())
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "FilterChip", CREAM)


static func _card_tap_area(theme: Theme) -> void:
	theme.set_type_variation("CardTapArea", "Button")
	for state in ["normal", "focus", "disabled"]:
		theme.set_stylebox(state, "CardTapArea", StyleBoxEmpty.new())
	for state in ["hover", "pressed", "hover_pressed"]:
		var outline := _box(Color(LAVENDER, 0.12), RADIUS, 0, 0)
		outline.set_border_width_all(3)
		outline.border_color = LAVENDER
		theme.set_stylebox(state, "CardTapArea", outline)


static func _switch(theme: Theme) -> void:
	theme.set_type_variation("Switch", "CheckButton")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "Switch", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Switch", INK)
	theme.set_icon("checked", "Switch", _switch_texture(LEAF, true))
	theme.set_icon("unchecked", "Switch", _switch_texture(Color(INK, 0.28), false))


static func _switch_texture(track: Color, is_on: bool) -> ImageTexture:
	var side := SWITCH_SIZE.y
	var image := Image.create_empty(SWITCH_SIZE.x, side, false, Image.FORMAT_RGBA8)
	var knob := Vector2(SWITCH_SIZE.x - side / 2.0 if is_on else side / 2.0, side / 2.0)
	for x in SWITCH_SIZE.x:
		for y in side:
			var point := Vector2(x + 0.5, y + 0.5)
			var spine := Vector2(clampf(point.x, side / 2.0, SWITCH_SIZE.x - side / 2.0), side / 2.0)
			var color := Color(track, track.a * clampf(side / 2.0 - point.distance_to(spine), 0.0, 1.0))
			image.set_pixel(x, y, color.blend(Color(CREAM, clampf(side / 2.0 - 5.0 - point.distance_to(knob), 0.0, 1.0))))
	return ImageTexture.create_from_image(image)


static func _button_variant(theme: Theme, type_name: String, color: Color, pressed_color: Color, radius: int) -> void:
	if type_name != "Button":
		theme.set_type_variation(type_name, "Button")
	theme.set_stylebox("normal", type_name, _button_box(color, radius, 0.0))
	theme.set_stylebox("hover", type_name, _button_box(color, radius, 0.05))
	for state in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, type_name, _sunk(_button_box(pressed_color, radius, 0.0 if pressed_color != color else -0.04)))
	theme.set_stylebox("disabled", type_name, _button_box(color.lerp(SAND, 0.65), radius, 0.0))
	theme.set_stylebox("focus", type_name, StyleBoxEmpty.new())


static func _button_box(color: Color, radius: int, shade: float) -> StyleBoxFlat:
	var shaded := color.lightened(shade) if shade >= 0.0 else color.darkened(-shade)
	var box := _box(shaded, radius, 20, 12)
	soften(box, 4, 2, 0.1)
	_raise(box, EDGE)
	return box


## The darker edge under a button is what makes it look thick.
static func _raise(box: StyleBoxFlat, edge: int) -> void:
	box.border_width_bottom = edge
	box.border_color = box.bg_color.darkened(EDGE_SHADE)


static func _sunk(box: StyleBoxFlat) -> StyleBoxFlat:
	_raise(box, 1)
	box.content_margin_top += EDGE - 1
	box.content_margin_bottom -= EDGE - 1
	box.shadow_size = 0
	return box


static func soften(box: StyleBoxFlat, blur: int, drop: float, strength: float) -> void:
	box.shadow_color = Color(INK, strength)
	box.shadow_size = blur
	box.shadow_offset = Vector2(0, drop)


static func _style_panels(theme: Theme) -> void:
	var card := _box(CREAM, RADIUS, 18, 16)
	soften(card, 8, 3, 0.12)
	theme.set_type_variation("CardPanel", "PanelContainer")
	theme.set_stylebox("panel", "CardPanel", card)
	theme.set_type_variation("ToastPanel", "PanelContainer")
	theme.set_stylebox("panel", "ToastPanel", _box(INK, RADIUS, 20, 12))
	theme.set_type_variation("PillPanel", "PanelContainer")
	theme.set_stylebox("panel", "PillPanel", _box(CREAM, RADIUS, 14, 8))
	theme.set_type_variation("WalletPill", "PanelContainer")
	theme.set_stylebox("panel", "WalletPill", _box(SAND, RADIUS, 18, 8))
	var sheet := _box(SAND, 0, 0, 0)
	sheet.corner_radius_top_left = TILE_RADIUS
	sheet.corner_radius_top_right = TILE_RADIUS
	soften(sheet, 18, -4, 0.22)
	theme.set_type_variation("SheetPanel", "PanelContainer")
	theme.set_stylebox("panel", "SheetPanel", sheet)
	var prize := _box(SUN, RADIUS, 18, 16)
	soften(prize, 8, 3, 0.12)
	theme.set_type_variation("PrizeReadyPanel", "PanelContainer")
	theme.set_stylebox("panel", "PrizeReadyPanel", prize)
	theme.set_type_variation("NavPanel", "PanelContainer")
	theme.set_stylebox("panel", "NavPanel", _box(CREAM, TILE_RADIUS, 8, 6))
	theme.set_type_variation("InsetPanel", "PanelContainer")
	theme.set_stylebox("panel", "InsetPanel", _box(SAND, RADIUS, 18, 16))
	theme.set_type_variation("SegmentTrack", "PanelContainer")
	theme.set_stylebox("panel", "SegmentTrack", _box(SAND_DARK, RADIUS, 6, 6))
	theme.set_type_variation("LavenderCard", "PanelContainer")
	theme.set_stylebox("panel", "LavenderCard", _box(LAVENDER.lightened(0.5), RADIUS, 18, 16))


static func _style_progress(theme: Theme) -> void:
	theme.set_stylebox("background", "ProgressBar", _box(SAND_DARK, 8, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", _box(SUN, 8, 0, 0))


static func _style_slider(theme: Theme) -> void:
	theme.set_stylebox("slider", "HSlider", _box(SAND_DARK, 6, 0, 5))
	theme.set_stylebox("grabber_area", "HSlider", _box(SUN, 6, 0, 5))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(SUN, 6, 0, 5))
	var grabber := _circle_texture(44, SUN)
	for name in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(name, "HSlider", grabber)


static func _style_scrollbar(theme: Theme) -> void:
	var track := StyleBoxEmpty.new()
	track.content_margin_left = 4
	track.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", track)
	var grabber := _box(SAND_DARK, 4, 4, 0)
	for name in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(name, "VScrollBar", grabber)


static func _circle_texture(size: int, color: Color) -> ImageTexture:
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size, size) / 2.0
	var radius := size / 2.0 - 2.0
	for y in size:
		for x in size:
			var distance := Vector2(x + 0.5, y + 0.5).distance_to(center)
			image.set_pixel(x, y, Color(color, clampf(radius - distance + 0.5, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func _style_text_edit(theme: Theme) -> void:
	var normal := _box(SAND, RADIUS / 2, 16, 12)
	var focus := _box(SAND, RADIUS / 2, 16, 12)
	focus.set_border_width_all(3)
	focus.border_color = LAVENDER
	theme.set_stylebox("normal", "TextEdit", normal)
	theme.set_stylebox("focus", "TextEdit", focus)
	theme.set_color("font_color", "TextEdit", INK)
	theme.set_color("font_placeholder_color", "TextEdit", Color(INK, 0.5))
	theme.set_color("caret_color", "TextEdit", INK)
	theme.set_color("selection_color", "TextEdit", Color(LAVENDER, 0.5))
