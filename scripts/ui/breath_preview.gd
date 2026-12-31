class_name BreathPreview
extends VBoxContainer

const CIRCLE_SIDE := 220.0

var _pattern: BreathPattern
var _elapsed: float = 0.0
var _circle: BreathingCircle
var _hint: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_circle = BreathingCircle.new()
	_circle.custom_minimum_size = Vector2.ONE * CIRCLE_SIDE
	_circle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_circle)
	_hint = UIKit.label("", "NightHeading", true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func show_exercise(exercise: Dictionary) -> void:
	_pattern = BreathPattern.new(exercise)
	_elapsed = 0.0
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	var step := _pattern.at(int(_elapsed))
	_circle.follow(step, _elapsed)
	_hint.text = hint(step)


static func hint(step: Dictionary) -> String:
	return UIKit.t(step["prompt"]) if step.has("prompt") else UIKit.t("med.phase." + str(step["name"]))
