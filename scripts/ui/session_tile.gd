class_name SessionTile
extends HomeTile

const HEIGHT := 250.0
const ANIMAL_SIDE := 190.0
const GREYED := preload("res://shaders/greyed.gdshader")

var _mode: String
var _grey := ShaderMaterial.new()


func _init(mode: String, on_press: Callable) -> void:
	_mode = mode
	_grey.shader = GREYED
	var style: Dictionary = SessionModes.STYLES[mode]
	super(style["tone"], style["animal"], ANIMAL_SIDE, HEIGHT, on_press)


func _ready() -> void:
	_add_scene(UIKit.t(SessionModes.STYLES[_mode]["title"]))
	for part: CanvasItem in find_children("*", "CanvasItem", true, false):
		part.use_parent_material = true
	refresh()


func refresh() -> void:
	var is_locked := SessionModes.is_locked(_mode)
	material = _grey if is_locked else null
	_status.text = _status_text(is_locked)
	if _loop != null and is_locked == _loop.is_running():
		if is_locked:
			_loop.pause()
		else:
			_loop.play()


func _status_text(is_locked: bool) -> String:
	if is_locked:
		return UIKit.t("home.locked")
	if _mode != SessionModes.FOCUS or not FocusService.is_active():
		return UIKit.fmt("ui.minutes", [SessionModes.saved_minutes(_mode)])
	var time := UIKit.mmss(FocusService.remaining_s())
	return UIKit.fmt("home.paused", [time]) if FocusService.state() == FocusTimer.State.PAUSED else time
