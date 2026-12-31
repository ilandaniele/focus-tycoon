class_name ScreenBase
extends Control

signal close_requested
signal open_requested(screen_name: String)

var _bg: ColorRect
var _root: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = ColorRect.new()
	_bg.color = ThemeFactory.SAND
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var area := SafeArea.current(get_viewport())
	var margin := SideMargins.new(_max_width(), 24 + area["left"], 24 + area["right"])
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_bottom", 24 + int(area["bottom"]))
	margin.add_theme_constant_override("margin_top", 48 + int(area["top"]))
	add_child(margin)
	_root = UIKit.vbox(16)
	margin.add_child(_root)
	I18n.locale_changed.connect(_rebuild)
	tree_exiting.connect(I18n.locale_changed.disconnect.bind(_rebuild), CONNECT_ONE_SHOT)
	_rebuild()


func go_back() -> void:
	_request_close()


func set_tint(color: Color) -> void:
	_bg.color = color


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


func _add_scroll_body() -> VBoxContainer:
	_scroll = UIKit.scroll_body(_root)
	var column := UIKit.vbox(16)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	return column


func _request_close() -> void:
	close_requested.emit()
