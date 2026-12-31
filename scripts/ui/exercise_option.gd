class_name ExerciseOption
extends PanelContainer

signal chosen
signal minutes_changed(minutes: int)

const TONE := "Night"

var minutes: int
var _exercise: Dictionary
var _details: VBoxContainer


func _init(exercise: Dictionary, initial_minutes: int) -> void:
	_exercise = exercise
	minutes = initial_minutes
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	var column := UIKit.vbox(8)
	add_child(column)
	var title := UIKit.button(UIKit.t("med.%s.name" % _exercise["id"]), chosen.emit, TONE + "Link")
	title.alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(title)
	_details = UIKit.vbox(12)
	column.add_child(_details)
	_details.add_child(_text("med.%s.desc" % _exercise["id"]))
	if _exercise.has("warning"):
		_details.add_child(_text(_exercise["warning"]))
	var options: Array = _exercise["durations"].map(func(value: Variant) -> Dictionary: return {"id": int(value), "text": UIKit.fmt("ui.minutes", [int(value)])})
	_details.add_child(UIKit.chips(options, minutes, _set_minutes, TONE + "Chip", true))
	set_open(false)


func set_open(is_open: bool) -> void:
	_details.visible = is_open
	theme_type_variation = TONE + ("RowOpen" if is_open else "Row")


func _text(key: String) -> MarginContainer:
	var inset := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		inset.add_theme_constant_override(side, 12)
	inset.add_child(UIKit.label(UIKit.t(key), TONE + "Label", true))
	return inset


func _set_minutes(value: int) -> void:
	minutes = value
	minutes_changed.emit(value)
