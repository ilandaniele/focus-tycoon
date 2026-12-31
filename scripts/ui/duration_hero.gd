class_name DurationHero
extends PanelContainer

signal minutes_changed(minutes: int)

const TONE := "Day"
const STEP_MIN := 5

var _minutes: int
var _limits: Dictionary = Config.economy["focus"]
var _title: Label
var _presets: ChipGroup
var _reward: AmountsRow


func _init(minutes: int) -> void:
	_minutes = minutes
	theme_type_variation = TONE + "Panel"


func _ready() -> void:
	var column := UIKit.vbox(16)
	add_child(column)
	var stepper := UIKit.hbox(12)
	column.add_child(stepper)
	stepper.add_child(_step_button(-STEP_MIN))
	_title = UIKit.label("", TONE + "Big", true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stepper.add_child(_title)
	stepper.add_child(_step_button(STEP_MIN))
	var options: Array = _limits["presets"].map(func(value: Variant) -> Dictionary: return {"id": int(value), "text": str(int(value))})
	_presets = UIKit.chips(options, _minutes, set_minutes, TONE + "Chip", true)
	column.add_child(_presets)
	_reward = AmountsRow.new(TONE)
	column.add_child(_reward)
	_show_minutes()


func set_minutes(minutes: int) -> void:
	_minutes = clampi(minutes, _limits["min_minutes"], _limits["max_minutes"])
	_show_minutes()
	minutes_changed.emit(_minutes)


func show_reward(total_minutes: int) -> void:
	_reward.show_amounts(UIKit.fmt("home.earn", [total_minutes]), SessionModes.reward_for(SessionModes.FOCUS, total_minutes), "+%d")


func _step_button(delta: int) -> Button:
	var button := UIKit.button("%+d" % delta, func() -> void: set_minutes(_minutes + delta), TONE + "Chip")
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.x = ThemeFactory.MIN_TOUCH * 1.4
	return button


func _show_minutes() -> void:
	_title.text = UIKit.fmt("ui.minutes", [_minutes])
	_presets.select(_minutes)
