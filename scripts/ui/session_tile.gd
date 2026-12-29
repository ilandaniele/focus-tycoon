class_name SessionTile
extends Button

const HEIGHT := 250.0
const ANIMAL_SIDE := 190.0
const ANIMAL_FPS := 4.0

var _mode: String
var _time: Label


func _init(mode: String, on_press: Callable) -> void:
	_mode = mode
	theme_type_variation = SessionModes.STYLES[mode]["tone"] + "Tile"
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(on_press)
	UIKit.add_press_feedback(self)


func _ready() -> void:
	var tone: String = SessionModes.STYLES[_mode]["tone"]
	add_child(TileLandscape.new(tone == "Night"))
	_add_animal()
	var column := UIKit.vbox(0)
	column.position = Vector2(26, 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(UIKit.label(UIKit.t(SessionModes.STYLES[_mode]["title"]), tone + "Title"))
	_time = UIKit.label("", tone + "Label")
	column.add_child(_time)
	refresh()


func refresh() -> void:
	var is_running := _mode == SessionModes.FOCUS and FocusService.is_active()
	_time.text = UIKit.mmss(FocusService.remaining_s()) if is_running else UIKit.fmt("ui.minutes", [SessionModes.saved_minutes(_mode)])


func _add_animal() -> void:
	var strip := ArtRegistry.animation("animals/" + SessionModes.STYLES[_mode]["animal"], "idle")
	var frames: int = ArtRegistry.ANIMATION_FRAMES["idle"]
	var frame := ArtRegistry.frame_size(strip, "idle")
	var animal := Sprite2D.new()
	animal.texture = strip
	animal.hframes = frames
	animal.centered = false
	animal.flip_h = true
	animal.scale = Vector2.ONE * ANIMAL_SIDE / maxf(frame.x, frame.y)
	add_child(animal)
	resized.connect(_place_animal.bind(animal, frame * animal.scale))
	_place_animal(animal, frame * animal.scale)
	if not UIKit.reduce_motion():
		var loop := animal.create_tween().set_loops()
		loop.tween_method(func(value: float) -> void: animal.frame = int(value) % frames, 0.0, float(frames), frames / ANIMAL_FPS)


func _place_animal(animal: Sprite2D, drawn: Vector2) -> void:
	animal.position = Vector2(size.x - drawn.x - 6.0, size.y - drawn.y - 8.0)
