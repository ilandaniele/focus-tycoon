class_name AmbientPicker
extends VBoxContainer

var _initial: String
var _on_select: Callable
var _current: Label
var _chips: ChipGroup


func _init(initial: String, on_select: Callable) -> void:
	_initial = initial
	_on_select = on_select


func _ready() -> void:
	var card := UIKit.card(self)
	card.add_child(UIKit.section_title(UIKit.t("focus.ambient")))
	_chips = AmbientChips.create(_initial, _select)
	_chips.visible = false
	var row := UIKit.hbox(12)
	_current = UIKit.label("", "", true)
	row.add_child(_current)
	row.add_child(UIKit.button(UIKit.t("focus.ambient.change"), _toggle))
	card.add_child(row)
	card.add_child(_chips)
	_show_current(_chips.selected_id)
	tree_exiting.connect(AudioService.end_preview)


func _toggle() -> void:
	_chips.visible = not _chips.visible


func _select(id: String) -> void:
	_on_select.call(id)
	_show_current(id)
	AudioService.preview_ambient(id)


func _show_current(id: String) -> void:
	_current.text = UIKit.t("focus.ambient." + id)
