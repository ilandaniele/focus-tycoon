class_name SessionTile
extends HomeTile

const HEIGHT := 250.0
const ANIMAL_SIDE := 190.0
const LOCK_SIDE := 58.0
const LOCK_ICON_SIDE := 34.0
const LOCK_MARGIN := 18.0
const LOCKED_TINT := Color(0.66, 0.64, 0.8)

var _mode: String
var _lock: PanelContainer


func _init(mode: String, on_press: Callable) -> void:
	_mode = mode
	var style: Dictionary = SessionModes.STYLES[mode]
	super(style["tone"], style["animal"], ANIMAL_SIDE, HEIGHT, on_press)


func _ready() -> void:
	_add_scene(UIKit.t(SessionModes.STYLES[_mode]["title"]))
	_add_lock()
	refresh()


func refresh() -> void:
	var is_locked := SessionModes.is_locked(_mode)
	_lock.visible = is_locked
	_landscape.modulate = LOCKED_TINT if is_locked else Color.WHITE
	_animal.modulate = _landscape.modulate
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


func _add_lock() -> void:
	_lock = PanelContainer.new()
	var disc := StyleBoxFlat.new()
	disc.bg_color = ThemeFactory.CREAM
	disc.set_corner_radius_all(int(LOCK_SIDE / 2.0))
	_lock.add_theme_stylebox_override("panel", disc)
	_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lock.offset_left = -LOCK_SIDE - LOCK_MARGIN
	_lock.offset_right = -LOCK_MARGIN
	_lock.offset_top = LOCK_MARGIN
	_lock.offset_bottom = LOCK_MARGIN + LOCK_SIDE
	var icon := UIKit.icon_rect("lock", LOCK_ICON_SIDE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock.add_child(icon)
	add_child(_lock)
