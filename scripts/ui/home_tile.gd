class_name HomeTile
extends Button

const ANIMAL_FPS := 4.0

var _tone: String
var _animal_id: String
var _animal_side: float
var _animal_inset := 6.0
var _landscape: TileLandscape
var _animal: Sprite2D
var _column: VBoxContainer
var _status: Label
var _loop: Tween


func _init(tone: String, animal_id: String, animal_side: float, height: float, on_press: Callable) -> void:
	_tone = tone
	_animal_id = animal_id
	_animal_side = animal_side
	theme_type_variation = tone + "Tile"
	custom_minimum_size = Vector2(0, height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(on_press)
	UIKit.add_press_feedback(self)


func _add_scene(title: String) -> void:
	_landscape = TileLandscape.new(_tone)
	add_child(_landscape)
	_add_animal()
	_column = UIKit.vbox(0)
	_column.position = Vector2(26, 20)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_column.add_child(UIKit.label(title, _tone + "Title"))
	_status = UIKit.label("", _tone + "Label")
	_column.add_child(_status)


func _add_animal() -> void:
	var strip := ArtRegistry.animation("animals/" + _animal_id, "idle")
	var frames: int = ArtRegistry.ANIMATION_FRAMES["idle"]
	var frame := ArtRegistry.frame_size(strip, "idle")
	_animal = Sprite2D.new()
	_animal.texture = strip
	_animal.hframes = frames
	_animal.centered = false
	_animal.flip_h = true
	_animal.scale = Vector2.ONE * _animal_side / maxf(frame.x, frame.y)
	add_child(_animal)
	resized.connect(_place_animal.bind(frame * _animal.scale))
	_place_animal(frame * _animal.scale)
	if not UIKit.reduce_motion():
		_loop = _animal.create_tween().set_loops()
		_loop.tween_method(func(value: float) -> void: _animal.frame = int(value) % frames, 0.0, float(frames), frames / ANIMAL_FPS)


func _place_animal(drawn: Vector2) -> void:
	_animal.position = Vector2(size.x - drawn.x - _animal_inset, size.y - drawn.y - 8.0)
