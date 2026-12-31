class_name RoundsCard
extends VBoxContainer

signal changed
signal preset_chosen(minutes: int)

var cycles: int
var break_min: int
var _minutes: int
var _focus_cfg: Dictionary = Config.economy["focus"]
var _cycle_chips: ChipGroup
var _break_box: VBoxContainer
var _break_chips: ChipGroup
var _pomodoro: ChipGroup


func _init(initial_cycles: int, initial_break: int, minutes: int) -> void:
	cycles = initial_cycles
	break_min = initial_break
	_minutes = minutes


func _ready() -> void:
	var card := UIKit.card(self)
	card.add_child(UIKit.section_title(UIKit.t("focus.cycles")))
	_cycle_chips = UIKit.chips(_options(range(1, int(_focus_cfg["max_cycles"]) + 1), "%d"), cycles, _set_cycles, "ChipButton", true)
	card.add_child(_cycle_chips)
	_break_box = UIKit.vbox(8)
	card.add_child(_break_box)
	_break_box.add_child(UIKit.label(UIKit.t("focus.break"), "MutedLabel"))
	_break_chips = UIKit.chips(_options(_focus_cfg["break_options"], UIKit.t("ui.minutes")), break_min, _set_break)
	_break_box.add_child(_break_chips)
	card.add_child(UIKit.label(UIKit.t("focus.pomodoro"), "MutedLabel"))
	_pomodoro = UIKit.chips(_pomodoro_options(), null, _apply_pomodoro, "ChipButton", true)
	card.add_child(_pomodoro)
	_refresh()


func set_minutes(minutes: int) -> void:
	_minutes = minutes
	_refresh()


func _options(values: Array, format: String) -> Array:
	return values.map(func(value: Variant) -> Dictionary: return {"id": int(value), "text": format % int(value)})


func _pomodoro_options() -> Array:
	return _focus_cfg["pomodoro"].map(func(preset: Dictionary) -> Dictionary:
		return {"id": preset["id"], "text": UIKit.fmt("focus.pomodoro.option", [int(preset["cycles"]), int(preset["minutes"])])})


func _set_cycles(value: int) -> void:
	cycles = value
	_refresh()
	changed.emit()


func _set_break(value: int) -> void:
	break_min = value
	_refresh()


func _apply_pomodoro(id: String) -> void:
	var matches: Array = _focus_cfg["pomodoro"].filter(func(preset: Dictionary) -> bool: return preset["id"] == id)
	cycles = int(matches[0]["cycles"])
	break_min = int(matches[0]["break_min"])
	preset_chosen.emit(int(matches[0]["minutes"]))


func _refresh() -> void:
	_cycle_chips.select(cycles)
	_break_chips.select(break_min)
	_break_box.visible = cycles > 1
	_pomodoro.select(_matching_pomodoro())


func _matching_pomodoro() -> Variant:
	for preset: Dictionary in _focus_cfg["pomodoro"]:
		if int(preset["minutes"]) == _minutes and int(preset["break_min"]) == break_min and int(preset["cycles"]) == cycles:
			return preset["id"]
	return null
