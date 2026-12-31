class_name StartCard
extends PanelContainer

signal start_requested
signal options_requested
signal closed

const ENTER_S := 0.22
const ENTER_SCALE := 0.96

var mode: String
var _tone: String
var _reward: AmountsRow


func _init(session_mode: String) -> void:
	mode = session_mode
	_tone = SessionModes.STYLES[mode]["tone"]
	theme_type_variation = _tone + "Panel"


func _ready() -> void:
	var column := UIKit.vbox(14)
	add_child(column)
	column.add_child(UIKit.label(_plan_text(), _tone + "Label"))
	column.add_child(UIKit.chips(_minute_options(), SessionModes.saved_minutes(mode), _set_minutes, _tone + "Chip", true))
	_reward = AmountsRow.new(_tone)
	column.add_child(_reward)
	_refresh_reward()
	column.add_child(UIKit.button(UIKit.t(SessionModes.STYLES[mode]["start"]), start_requested.emit, _tone + "Start"))
	var links := UIKit.hbox(8)
	column.add_child(links)
	for link: Array in [["ui.back", closed.emit], ["home.options", options_requested.emit]]:
		var button := UIKit.button(UIKit.t(link[0]), link[1], _tone + "Link")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(button)
	_enter()


func _plan_text() -> String:
	var detail := SessionModes.detail(mode)
	var rounds := SessionModes.rounds(mode)
	return detail if rounds == 1 else "%s · %s" % [detail, UIKit.fmt("home.rounds", [rounds])]


func _minute_options() -> Array:
	return SessionModes.minute_options(mode).map(func(minutes: Variant) -> Dictionary: return {"id": int(minutes), "text": str(int(minutes))})


func _set_minutes(minutes: int) -> void:
	SessionModes.save_minutes(mode, minutes)
	_refresh_reward()


func _refresh_reward() -> void:
	_reward.show_amounts(UIKit.fmt("home.earn", [SessionModes.total_minutes(mode)]), SessionModes.expected_reward(mode), "+%d")


func _enter() -> void:
	if UIKit.reduce_motion():
		return
	modulate.a = 0.0
	resized.connect(func() -> void: pivot_offset = Vector2(size.x * (0.25 if mode == SessionModes.FOCUS else 0.75), size.y))
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, ENTER_S)
	tween.tween_property(self, "scale", Vector2.ONE, ENTER_S).from(Vector2.ONE * ENTER_SCALE)
