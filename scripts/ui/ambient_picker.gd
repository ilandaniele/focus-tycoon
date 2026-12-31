class_name AmbientPicker
extends VBoxContainer

var _initial: String
var _on_select: Callable
var _tone: String
var _current: Label
var _chips: ChipGroup


func _init(initial: String, on_select: Callable, tone: String = "") -> void:
	_tone = tone
	_initial = initial
	_on_select = on_select


func _ready() -> void:
	var card := UIKit.card(self, SessionTheme.variation(_tone, "Card"))
	card.add_child(UIKit.label(UIKit.t("focus.ambient"), SessionTheme.variation(_tone, "Heading"), true))
	_chips = AmbientChips.create(_initial, _select, SessionTheme.variation(_tone, "Chip"))
	_chips.visible = false
	var row := UIKit.hbox(12)
	_current = UIKit.label("", SessionTheme.variation(_tone, "Label"), true)
	row.add_child(_current)
	row.add_child(UIKit.button(UIKit.t("focus.ambient.change"), _toggle, SessionTheme.variation(_tone, "Chip")))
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
