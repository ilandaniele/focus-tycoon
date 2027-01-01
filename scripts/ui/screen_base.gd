class_name ScreenBase
extends Control

signal close_requested
signal open_requested(screen_name: String)

enum Backdrop { NONE, STILL, LIVE }

const SHEET_TOP := 150.0
const WIDE_SHEET := 1240.0

var _bg: ColorRect
var _root: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = UIKit.vbox(16)
	_add_frame(_root)
	I18n.locale_changed.connect(_rebuild)
	tree_exiting.connect(I18n.locale_changed.disconnect.bind(_rebuild), CONNECT_ONE_SHOT)
	_rebuild()


## How much of the park stays in view behind this screen.
func backdrop() -> Backdrop:
	return Backdrop.STILL


func go_back() -> void:
	_request_close()


func set_tint(color: Color) -> void:
	_bg.color = color


func _add_frame(content: VBoxContainer) -> void:
	var area := SafeArea.current(get_viewport())
	var top := 0.0
	if backdrop() == Backdrop.NONE:
		_bg = ColorRect.new()
		_bg.color = ThemeFactory.SAND
		_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_bg)
	else:
		top = SHEET_TOP + area["top"]
		add_backdrop()
		var sheet := Panel.new()
		sheet.theme_type_variation = "SheetPanel"
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.offset_top = top
		add_child(sheet)
	var margin := SideMargins.new(_max_width(), 24 + area["left"], 24 + area["right"])
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = top
	margin.add_theme_constant_override("margin_bottom", 24 + int(area["bottom"]))
	margin.add_theme_constant_override("margin_top", 24 if top > 0.0 else 48 + int(area["top"]))
	add_child(margin)
	margin.add_child(content)


## Closes on release: closing on the press would hand the rest of the touch to the park.
func add_backdrop() -> void:
	var outside := Control.new()
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_request_close())
	add_child(outside)


func _max_width() -> float:
	return SideMargins.PHONE_WIDTH


func _build(_container: VBoxContainer) -> void:
	pass


func _rebuild() -> void:
	var scroll_position := _scroll.scroll_vertical if is_instance_valid(_scroll) else 0
	UIKit.clear(_root)
	_scroll = null
	_build(_root)
	if scroll_position > 0 and _scroll != null:
		_restore_scroll.call_deferred(scroll_position)


func _restore_scroll(value: int) -> void:
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = value


func _add_header(title: String, tone: String = "") -> void:
	_root.add_child(UIKit.screen_header(title, _request_close, tone))


func _add_card_columns() -> CardColumns:
	_scroll = UIKit.scroll_body(_root)
	var columns := CardColumns.new()
	_scroll.add_child(columns)
	return columns


func _add_scroll_body() -> VBoxContainer:
	_scroll = UIKit.scroll_body(_root)
	var column := UIKit.vbox(16)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	return column


func _request_close() -> void:
	close_requested.emit()
