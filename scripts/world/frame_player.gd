class_name FramePlayer
extends RefCounted

const FADE_SECONDS := 0.22
const TURN_SECONDS := 0.26
const NARROWEST := 0.12

var _sprite: Sprite2D
var _paint := ShaderMaterial.new()
var _phase := 0.0
var _fade_left := 0.0
var _turn_left := 0.0
var _wants_left := false
var _next_strip: Texture2D
var _next_frames := 1


func _init(sprite: Sprite2D, shader: Shader) -> void:
	_sprite = sprite
	_paint.shader = shader
	_sprite.material = _paint


func show(strip: Texture2D, frames: int) -> void:
	if _next_strip != null:
		_next_strip = strip
		_next_frames = frames
		return
	if _sprite.texture != null and _sprite.texture != strip:
		_paint.set_shader_parameter("past_strip", _sprite.texture)
		_paint.set_shader_parameter("past_frames", float(_sprite.hframes))
		_paint.set_shader_parameter("past_frame", float(_sprite.frame))
		_fade_left = FADE_SECONDS
	_swap(strip, frames)
	_draw()


## Changes to a strip seen from another side: the swap happens while the body is narrow.
func turn_to(strip: Texture2D, frames: int) -> void:
	_next_strip = strip
	_next_frames = frames
	_begin_turn()


func _swap(strip: Texture2D, frames: int) -> void:
	_phase = 0.0
	_sprite.frame = 0
	_sprite.texture = strip
	_sprite.hframes = frames
	_paint.set_shader_parameter("frames", float(frames))


func face(left: bool) -> void:
	if left != _wants_left:
		_wants_left = left
		_begin_turn()


func _begin_turn() -> void:
	if _turn_left <= TURN_SECONDS / 2.0:
		_turn_left = TURN_SECONDS - _turn_left


func advance(delta: float, frames_per_second: float) -> void:
	_phase = fposmod(_phase + delta * frames_per_second, _sprite.hframes)
	_fade_left = maxf(0.0, _fade_left - delta)
	_advance_turn(delta)
	_draw()


func _advance_turn(delta: float) -> void:
	if _turn_left == 0.0:
		return
	var before := _turn_left
	_turn_left = maxf(0.0, _turn_left - delta)
	if before > TURN_SECONDS / 2.0 and _turn_left <= TURN_SECONDS / 2.0:
		_sprite.flip_h = _wants_left
		if _next_strip != null:
			_fade_left = 0.0
			_swap(_next_strip, _next_frames)
			_next_strip = null
	_paint.set_shader_parameter("turn", maxf(NARROWEST, absf(cos(PI * (1.0 - _turn_left / TURN_SECONDS)))))


func _draw() -> void:
	_sprite.frame = mini(int(_phase), _sprite.hframes - 1)
	_paint.set_shader_parameter("frame", float(_sprite.frame))
	_paint.set_shader_parameter("next_mix", smoothstep(0.0, 1.0, _phase - _sprite.frame) if _sprite.hframes > 1 else 0.0)
	_paint.set_shader_parameter("past_mix", smoothstep(0.0, 1.0, _fade_left / FADE_SECONDS))
