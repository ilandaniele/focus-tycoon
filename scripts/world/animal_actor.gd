class_name AnimalActor
extends Node2D

const WALK_PX_PER_SECOND := 56.0
const REDUCED_MOTION_FACTOR := 0.5
const PAUSE_SECONDS := Vector2(1.5, 4.5)
const START_DELAY_SECONDS := Vector2(0.0, 3.0)
const TURN_SECONDS := 0.3
const WANDER_STEP_PX := 160.0
const KEEP_WALKING_CHANCE := 0.35
const BOB_HEIGHT := 3.0
const BOB_SECONDS := 0.35
const SQUASH := Vector2(1.06, 0.94)
const STRETCH := Vector2(0.94, 1.06)
const ANIMATION_FPS := {"idle": 6.0, "walk": 10.0}
const GESTURE_CHANCE := 0.55
const FLY_HEIGHT := 30.0
const HOP_HEIGHT := 9.0
const HOP_SECONDS := 0.17
const RIPPLE_LIFT := 6.0
const RIPPLE_SECONDS := 1.1
const RIPPLE_SWELL := 1.18
const MIN_TOUCH_SIDE := 56.0
const SWIMMER_MATERIAL := preload("res://shaders/swimmer.tres")

var species_id := ""
var enclosure_uid := ""

var _points: Array[Vector2] = []
var _pixels_per_second := WALK_PX_PER_SECOND
var _wander_rng := RandomNumberGenerator.new()
var _art_key := ""
var _current_anim := ""
var _rest_scale := Vector2.ONE
var _motion_factor := 1.0
var _reduce_motion := false
var _moves := "walk"
var _rest_position := Vector2.ZERO
var _strips: Dictionary = {}
var _rest_tint := Color.WHITE
var _move_tween: Tween
var _bob_tween: Tween
var _frame_tween: Tween
var _hop_tween: Tween
var _ripple_tween: Tween
var _gesture_tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _shadow: Sprite2D = $Shadow


func setup(new_species_id: String, new_enclosure_uid: String, points: Array[Vector2]) -> void:
	species_id = new_species_id
	enclosure_uid = new_enclosure_uid
	var species: Dictionary = Config.species[species_id]
	_moves = species.get("moves", "walk")
	_begin("animals/" + species_id, WALK_PX_PER_SECOND * float(species["speed"]), float(species["scale"]))
	set_points(points)


func _begin(art_key: String, pixels_per_second: float, art_scale: float) -> void:
	_art_key = art_key
	_wander_rng.randomize()
	_pixels_per_second = pixels_per_second
	_load_strips()
	_sprite.centered = false
	if _strips.is_empty():
		_sprite.texture = ArtRegistry.get_texture(art_key)
		_sprite.offset = -ArtRegistry.animal_pivot(_sprite.texture.get_size())
	else:
		_sprite.offset = -ArtRegistry.animal_pivot(ArtRegistry.frame_size(_strips["idle"]))
	_rest_scale = Vector2.ONE * art_scale
	_sprite.scale = _rest_scale
	_shadow.texture = ArtRegistry.get_texture("fx/ripple" if _moves == "swim" else "fx/shadow")
	_shadow.scale = _rest_scale
	if _moves == "swim":
		_sprite.material = SWIMMER_MATERIAL
		_shadow.position.y = -RIPPLE_LIFT
	elif _moves == "fly":
		_rest_position = Vector2(0, -FLY_HEIGHT)
	GameState.settings_changed.connect(_on_setting_changed)


func set_points(points: Array[Vector2]) -> void:
	_points = points
	position = _points.pick_random()
	_restart()


func _exit_tree() -> void:
	_kill_tweens()


func _load_strips() -> void:
	for anim: String in ANIMATION_FPS:
		var strip := ArtRegistry.animation(_art_key, anim)
		if strip == null:
			_strips.clear()
			return
		_strips[anim] = strip


func _on_setting_changed(key: String) -> void:
	if key == "reduce_motion":
		_restart()


func _restart() -> void:
	_kill_tweens()
	_reduce_motion = GameState.settings.get("reduce_motion", false)
	_motion_factor = REDUCED_MOTION_FACTOR if _reduce_motion else 1.0
	if not _reduce_motion:
		if _strips.is_empty() or _moves == "fly":
			_start_bob()
		if _moves == "swim":
			_start_ripple()
	_play("idle")
	_move_tween = create_tween()
	_move_tween.tween_interval(_wander_rng.randf_range(START_DELAY_SECONDS.x, START_DELAY_SECONDS.y))
	_move_tween.tween_callback(_wander_step)


func _kill_tweens() -> void:
	for tween in [_move_tween, _bob_tween, _frame_tween, _hop_tween, _ripple_tween]:
		if tween != null:
			tween.kill()
	_current_anim = ""
	_settle()
	_shadow.scale = _rest_scale


func _settle() -> void:
	if _gesture_tween != null:
		_gesture_tween.kill()
	_sprite.position = _rest_position
	_sprite.scale = _rest_scale
	_sprite.rotation = 0.0
	_sprite.self_modulate = _rest_tint


func greet() -> void:
	if not _reduce_motion:
		_gesture("hop", 0.0)


func hits(world_pos: Vector2) -> bool:
	var frame := _sprite.get_rect()
	frame.size.y -= ArtRegistry.FOOT_MARGIN
	var missing := (Vector2.ONE * MIN_TOUCH_SIDE - frame.size * _sprite.scale).max(Vector2.ZERO) / _sprite.scale
	return frame.grow_individual(missing.x / 2.0, missing.y / 2.0, missing.x / 2.0, missing.y / 2.0).has_point(_sprite.to_local(world_pos))


func tag_height() -> float:
	return (_sprite.get_rect().size.y - ArtRegistry.FOOT_MARGIN) * _sprite.scale.y - _rest_position.y


func _gesture(gesture: String, pause: float) -> void:
	_settle()
	_gesture_tween = AnimalGestures.play(gesture, _sprite, pause)


func _maybe_gesture(pause: float) -> void:
	var gestures := _gestures()
	if _reduce_motion or gestures.is_empty() or _wander_rng.randf() >= GESTURE_CHANCE:
		return
	_gesture(gestures[_wander_rng.randi_range(0, gestures.size() - 1)], pause)


func _gestures() -> Array:
	return AnimalGestures.BY_MOVES[_moves]


func _start_ripple() -> void:
	_ripple_tween = create_tween().set_loops()
	_ripple_tween.tween_property(_shadow, "scale", _rest_scale * RIPPLE_SWELL, RIPPLE_SECONDS).set_trans(Tween.TRANS_SINE)
	_ripple_tween.tween_property(_shadow, "scale", _rest_scale, RIPPLE_SECONDS).set_trans(Tween.TRANS_SINE)


func _start_hops() -> void:
	_settle()
	_hop_tween = create_tween().set_loops()
	_hop_tween.tween_property(_sprite, "position:y", _rest_position.y - HOP_HEIGHT, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(_sprite, "position:y", _rest_position.y, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _stop_hops() -> void:
	if _hop_tween != null:
		_hop_tween.kill()
	_settle()


func _start_bob() -> void:
	_bob_tween = create_tween().set_loops()
	_bob_tween.tween_property(_sprite, "position:y", _rest_position.y - BOB_HEIGHT, BOB_SECONDS).set_trans(Tween.TRANS_SINE)
	_bob_tween.parallel().tween_property(_sprite, "scale", _rest_scale * STRETCH, BOB_SECONDS)
	_bob_tween.tween_property(_sprite, "position:y", _rest_position.y, BOB_SECONDS).set_trans(Tween.TRANS_SINE)
	_bob_tween.parallel().tween_property(_sprite, "scale", _rest_scale * SQUASH, BOB_SECONDS)


func _play(anim: String) -> void:
	if _strips.is_empty() or anim == _current_anim:
		return
	_current_anim = anim
	if _frame_tween != null:
		_frame_tween.kill()
	var strip: Texture2D = _strips[anim]
	_sprite.frame = 0
	_sprite.texture = strip
	_sprite.hframes = ArtRegistry.ANIMATION_FRAMES
	if anim == "idle" and _reduce_motion:
		return
	var frames := _sprite.hframes
	_frame_tween = create_tween().set_loops()
	_frame_tween.tween_method(_show_frame, 0.0, float(frames), frames / (_fps(anim) * _motion_factor))


func _fps(anim: String) -> float:
	var base: float = ANIMATION_FPS[anim]
	return AnimalWander.walk_fps(base, _pixels_per_second / WALK_PX_PER_SECOND) if anim == "walk" else base


func _show_frame(value: float) -> void:
	_sprite.frame = mini(int(value), _sprite.hframes - 1)


func _wander_step() -> void:
	var target := _next_point()
	var pause := _pause_seconds()
	_move_tween = create_tween()
	if target.x != position.x and (target.x < position.x) != _sprite.flip_h:
		_move_tween.tween_callback(_play.bind("idle"))
		_move_tween.tween_interval(TURN_SECONDS / _motion_factor)
		_move_tween.tween_callback(_face.bind(target.x < position.x))
	_move_tween.tween_callback(_play.bind("walk"))
	if _moves == "hop" and not _reduce_motion:
		_move_tween.tween_callback(_start_hops)
	var walk := _move_tween.tween_property(self, "position", target, maxf(position.distance_to(target), 1.0) / (_pixels_per_second * _motion_factor))
	if _eases_steps():
		walk.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _moves == "hop":
		_move_tween.tween_callback(_stop_hops)
	if pause > 0.0:
		_move_tween.tween_callback(_play.bind("idle"))
		_move_tween.tween_callback(_maybe_gesture.bind(pause))
		_move_tween.tween_interval(pause / _motion_factor)
		_move_tween.tween_callback(_settle)
	_move_tween.tween_callback(_wander_step)


func _face(left: bool) -> void:
	_sprite.flip_h = left


func _eases_steps() -> bool:
	return true


func _pause_seconds() -> float:
	if _wander_rng.randf() < KEEP_WALKING_CHANCE:
		return 0.0
	return _wander_rng.randf_range(PAUSE_SECONDS.x, PAUSE_SECONDS.y)


func _next_point() -> Vector2:
	return AnimalWander.next_point(_points, position, WANDER_STEP_PX, _wander_rng)
