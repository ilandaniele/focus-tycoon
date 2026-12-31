class_name SkyBird
extends Node2D

const FRAMES := 12
const FLAP_SECONDS := Vector2(1.2, 2.8)
const GLIDE_SECONDS := Vector2(0.5, 1.6)
const SWAY_PX := 26.0
const SWAY_SECONDS := 5.0
const FADE_PX := 160.0
const SHADOW_SCALE := 0.55
const SHADOW_STRENGTH := 0.35
const SHADER := preload("res://shaders/animal.gdshader")

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _speed := 0.0
var _beats := 0.0
var _height := 0.0
var _travelled := 0.0
var _clock := 0.0
var _phase_left := 0.0
var _gliding := false
var _sprite := Sprite2D.new()
var _shadow := Sprite2D.new()
var _player: FramePlayer


func setup(bird: String, look: Dictionary, route: Array[Vector2]) -> void:
	_from = route[0]
	_to = route[1]
	_speed = float(look["speed"])
	_beats = float(look["beats"])
	_height = float(look["height"])
	_clock = randf() * SWAY_SECONDS
	_shadow.texture = ArtRegistry.get_texture("fx/shadow")
	_shadow.scale = Vector2.ONE * SHADOW_SCALE
	add_child(_shadow)
	add_child(_sprite)
	var away := _to.y < _from.y
	_player = FramePlayer.new(_sprite, SHADER)
	_player.show(ArtRegistry.animation("flyers/" + bird, "walk_away" if away else "walk"), FRAMES)
	_sprite.flip_h = _to.x < _from.x
	_advance(0.0)


func _process(delta: float) -> void:
	_advance(delta)
	if _travelled >= _from.distance_to(_to):
		queue_free()


func _advance(delta: float) -> void:
	_clock += delta
	_travelled += _speed * delta
	var length := _from.distance_to(_to)
	var sway := sin(TAU * _clock / SWAY_SECONDS) * SWAY_PX
	position = _from.move_toward(_to, _travelled)
	_sprite.position.y = -_height + sway
	var seen := clampf(minf(_travelled, length - _travelled) / FADE_PX, 0.0, 1.0)
	_sprite.self_modulate.a = seen
	_shadow.self_modulate.a = seen * SHADOW_STRENGTH
	_beat(delta)


## Flaps for a while and then glides with the wings open.
func _beat(delta: float) -> void:
	_phase_left -= delta
	if _phase_left <= 0.0 and (_gliding or _sprite.frame == 0):
		_gliding = not _gliding
		var span := GLIDE_SECONDS if _gliding else FLAP_SECONDS
		_phase_left = randf_range(span.x, span.y)
	_player.advance(delta, 0.0 if _gliding else _beats)
