class_name SessionTheme
extends RefCounted

const TONES := {
	"Day": {"base": ThemeFactory.SUN, "ink": ThemeFactory.DAY_INK, "soft": Color("FFD27A"), "row": Color("FFD27A"), "strong": Color("4A2606"), "on_strong": Color("FFF3D6")},
	"Night": {"base": ThemeFactory.VIOLET, "ink": Color("FFFFFF"), "soft": Color("5645A0"), "row": Color("45358A"), "strong": Color("F3E9FF"), "on_strong": Color("382B73")},
	"Calm": {"base": Color("1F7A6B"), "ink": Color("FFFFFF"), "soft": Color("176054"), "row": Color("176054"), "strong": Color("E6FBF3"), "on_strong": Color("124A40")},
}
const PLAIN := {"Title": "TitleLabel", "Heading": "HeaderLabel", "Label": "", "Chip": "ChipButton", "Card": "CardPanel"}
const FONT_STATES: Array[String] = ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]


static func variation(tone: String, part: String) -> String:
	return PLAIN[part] if tone == "" else tone + part


static func apply(theme: Theme, scale: float) -> void:
	for tone: String in TONES:
		var colors: Dictionary = TONES[tone]
		_label(theme, tone + "Title", colors["ink"], 1.5 * scale)
		_label(theme, tone + "Big", colors["ink"], 2.3 * scale)
		_label(theme, tone + "Heading", colors["ink"], 1.15 * scale)
		_label(theme, tone + "Label", colors["ink"], 0.9 * scale)
		theme.set_font("font", tone + "Big", theme.get_font("font", "BigLabel"))
		theme.set_font("font", tone + "Title", theme.get_font("font", "TitleLabel"))
		theme.set_font("font", tone + "Heading", theme.get_font("font", "TitleLabel"))
		theme.set_type_variation(tone + "Panel", "PanelContainer")
		theme.set_stylebox("panel", tone + "Panel", ThemeFactory._box(colors["base"], ThemeFactory.TILE_RADIUS, 26, 22))
		_panel(theme, tone + "Row", colors["row"], 12, 8)
		_panel(theme, tone + "RowOpen", colors["base"], 12, 8)
		_panel(theme, tone + "Card", colors["row"], 24, 16)
		_button(theme, tone + "Tile", colors["base"], colors["ink"], ThemeFactory.TILE_RADIUS)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			ThemeFactory.soften(theme.get_stylebox(state, tone + "Tile"), 14, 6, 0.18)
		_button(theme, tone + "Link", Color(colors["base"], 0.0), colors["ink"], ThemeFactory.RADIUS)
		_button(theme, tone + "Start", colors["strong"], colors["on_strong"], ThemeFactory.RADIUS)
		theme.set_font_size("font_size", tone + "Start", roundi(ThemeFactory.BASE_FONT * 1.15 * scale))
		_button(theme, tone + "Chip", colors["soft"], colors["ink"], ThemeFactory.RADIUS)
		for state in ["icon_normal_color", "icon_hover_color"]:
			theme.set_color(state, tone + "Chip", colors["ink"])
		for state in ["pressed", "hover_pressed"]:
			theme.set_stylebox(state, tone + "Chip", ThemeFactory._box(colors["strong"], ThemeFactory.RADIUS, 12, 12))
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(state, tone + "Chip", colors["on_strong"])
		theme.set_type_variation(tone + "Progress", "ProgressBar")
		theme.set_stylebox("background", tone + "Progress", ThemeFactory._box(colors["soft"], 8, 0, 0))
		theme.set_stylebox("fill", tone + "Progress", ThemeFactory._box(colors["strong"], 8, 0, 0))


static func _panel(theme: Theme, type_name: String, color: Color, pad_h: int, pad_v: int) -> void:
	theme.set_type_variation(type_name, "PanelContainer")
	theme.set_stylebox("panel", type_name, ThemeFactory._box(color, ThemeFactory.RADIUS, pad_h, pad_v))


static func _label(theme: Theme, type_name: String, color: Color, ratio: float) -> void:
	theme.set_type_variation(type_name, "Label")
	theme.set_color("font_color", type_name, color)
	theme.set_font_size("font_size", type_name, roundi(ThemeFactory.BASE_FONT * ratio))


static func _button(theme: Theme, type_name: String, color: Color, ink: Color, radius: int) -> void:
	theme.set_type_variation(type_name, "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, type_name, ThemeFactory._box(color, radius, 12, 12))
	theme.set_stylebox("focus", type_name, StyleBoxEmpty.new())
	for state in FONT_STATES:
		theme.set_color(state, type_name, ink)
