class_name SessionTile
extends Button

const HEIGHT := 250.0
const ANIMAL_SIDE := 190.0
const ANIMAL_FPS := 4.0
const LOCK_SIDE := 58.0
const LOCK_ICON_SIDE := 34.0
const LOCK_MARGIN := 18.0
const LOCKED_TINT := Color(0.66, 0.64, 0.8)

var _mode: String
var _time: Label
var _landscape: TileLandscape
var _animal: Sprite2D
var _lock: PanelContainer
var _loop: Tween


func _init(mode: String, on_press: Callable) -> void:
	_mode = mode
	theme_type_variation = SessionModes.STYLES[mode]["tone"] + "Tile"
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(on_press)
	UIKit.add_press_feedback(self)


func _ready() -> void:
	var tone: String = SessionModes.STYLES[_mode]["tone"]
	_landscape = TileLandscape.new(tone == "Night")
	add_child(_landscape)
	_add_animal()
	_add_lock()
	var column := UIKit.vbox(0)
	column.position = Vector2(26, 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(UIKit.label(UIKit.t(SessionModes.STYLES[_mode]["title"]), tone + "Title"))
	_time = UIKit.label("", tone + "Label")
	column.add_child(_time)
	refresh()


func refresh() -> void:
	var is_locked := SessionModes.is_locked(_mode)
	_lock.visible = is_locked
	_landscape.modulate = LOCKED_TINT if is_locked else Color.WHITE
	_animal.modulate = _landscape.modulate
	_time.text = _status_text(is_locked)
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


func _add_animal() -> void:
	var strip := ArtRegistry.animation("animals/" + SessionModes.STYLES[_mode]["animal"], "idle")
	var frames: int = ArtRegistry.ANIMATION_FRAMES["idle"]
	var frame := ArtRegistry.frame_size(strip, "idle")
	var animal := Sprite2D.new()
	_animal = animal
	animal.texture = strip
	animal.hframes = frames
	animal.centered = false
	animal.flip_h = true
	animal.scale = Vector2.ONE * ANIMAL_SIDE / maxf(frame.x, frame.y)
	add_child(animal)
	resized.connect(_place_animal.bind(animal, frame * animal.scale))
	_place_animal(animal, frame * animal.scale)
	if not UIKit.reduce_motion():
		_loop = animal.create_tween().set_loops()
		_loop.tween_method(func(value: float) -> void: animal.frame = int(value) % frames, 0.0, float(frames), frames / ANIMAL_FPS)


func _place_animal(animal: Sprite2D, drawn: Vector2) -> void:
	animal.position = Vector2(size.x - drawn.x - 6.0, size.y - drawn.y - 8.0)
