class_name WorldFx
extends RefCounted

const POP_SECONDS := 0.35
const POP_START_RATIO := 0.6
const HEART_RISE := 34.0
const HEART_SIDE := 40.0
const HEART_SECONDS := 0.9
const GLITTER_AMOUNT := 5
const GLITTER_SECONDS := 1.6
const BURST_AMOUNT := 18
const BURST_LIFETIME := 0.8
const BURST_GRAVITY := Vector2(0, 420)
const BURST_COLORS: Array[Color] = [Color("FFF8EC"), Color("7FD1B9"), Color("F6D88A"), Color("F08A6C")]


static func celebrate(parent: Node2D, at: Vector2, target: Node2D = null) -> void:
	AudioService.play_sfx("pop")
	if UIKit.reduce_motion():
		return
	if target != null:
		pop(target)
	burst(parent, at)


static func pop(target: Node2D) -> void:
	if UIKit.reduce_motion():
		return
	var rest_scale := target.scale
	target.scale = rest_scale * POP_START_RATIO
	target.create_tween().tween_property(target, "scale", rest_scale, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func heart(parent: Node2D, height: float) -> void:
	AudioService.play_sfx("pop")
	rise(parent, "fx/heart", height / 2.0)


## A small picture that floats up from a node and fades away.
static func rise(parent: Node2D, art_key: String, height: float, side: float = 0.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = ArtRegistry.get_texture(art_key)
	if side > 0.0:
		sprite.scale = Vector2.ONE * side / sprite.texture.get_width()
	sprite.position = Vector2(HEART_SIDE, -height)
	sprite.z_index = 10
	parent.add_child(sprite)
	var tween := sprite.create_tween()
	if not UIKit.reduce_motion():
		tween.tween_property(sprite, "position:y", sprite.position.y - HEART_RISE, HEART_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, HEART_SECONDS / 2.0).set_delay(HEART_SECONDS / 2.0)
	tween.tween_callback(sprite.queue_free)


static func burst(parent: Node, at: Vector2, amount: int = BURST_AMOUNT, power: float = 1.0) -> void:
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.z_index = 10
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = BURST_LIFETIME * sqrt(power)
	particles.direction = Vector2.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 180.0 * power
	particles.initial_velocity_max = 300.0 * power
	particles.gravity = BURST_GRAVITY
	particles.scale_amount_min = 8.0
	particles.scale_amount_max = 13.0
	particles.color_initial_ramp = _palette_ramp()
	particles.color_ramp = _fade_ramp()
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.emitting = true


static func glitter(parent: Node2D, height: float) -> void:
	var sparks := CPUParticles2D.new()
	sparks.texture = ArtRegistry.get_texture("fx/spark")
	sparks.position = Vector2(0, -height / 2.0)
	sparks.z_index = 1
	sparks.amount = GLITTER_AMOUNT
	sparks.lifetime = GLITTER_SECONDS
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = height / 2.0
	sparks.gravity = Vector2(0, -14)
	sparks.scale_amount_min = 0.5
	sparks.color_ramp = _fade_ramp()
	parent.add_child(sparks)


static func _palette_ramp() -> Gradient:
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	for i in BURST_COLORS.size():
		offsets.append(float(i) / BURST_COLORS.size())
	gradient.offsets = offsets
	gradient.colors = PackedColorArray(BURST_COLORS)
	return gradient


static func _fade_ramp() -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return gradient
