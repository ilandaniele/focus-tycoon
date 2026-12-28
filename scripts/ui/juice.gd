class_name Juice
extends RefCounted

const ENTER_SCALE := 0.9
const ENTER_SECONDS := 0.28
const STAGGER_SECONDS := 0.07
const BUMP_SCALE := 1.12
const BUMP_SECONDS := 0.25
const FLOAT_RISE := 46.0
const FLOAT_SECONDS := 0.9
const HAPTIC_MS := 30
const CONFETTI_AMOUNT := 44
const CONFETTI_POWER := 2.4
const SHAKE_DEGREES := 7.0
const SHAKE_STEP := 0.06


static func celebrate(over: Control, sound: String = "coin") -> void:
	AudioService.play_sfx(sound)
	Platform.haptic(HAPTIC_MS)
	if UIKit.reduce_motion():
		return
	for side: float in [0.25, 0.75]:
		WorldFx.burst(over, over.size * Vector2(side, 0.45), CONFETTI_AMOUNT, CONFETTI_POWER)


static func enter(node: Control, order: int = 0) -> void:
	var tween := node.create_tween().set_parallel()
	node.modulate.a = 0.0
	tween.tween_property(node, "modulate:a", 1.0, UIKit.FADE_SECONDS).set_delay(order * STAGGER_SECONDS)
	if UIKit.reduce_motion():
		return
	_pivot_at_center(node)
	node.scale = Vector2.ONE * ENTER_SCALE
	tween.tween_property(node, "scale", Vector2.ONE, ENTER_SECONDS).set_delay(order * STAGGER_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func bump(node: Control) -> void:
	if UIKit.reduce_motion():
		return
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * BUMP_SCALE
	node.create_tween().tween_property(node, "scale", Vector2.ONE, BUMP_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


static func shake(node: Control) -> Tween:
	node.pivot_offset = node.size / 2.0
	var tween := node.create_tween()
	for angle: float in [SHAKE_DEGREES, -SHAKE_DEGREES, SHAKE_DEGREES, 0.0]:
		tween.tween_property(node, "rotation_degrees", angle, SHAKE_STEP)
	return tween


static func float_gain(from: Control, amount: int) -> void:
	if UIKit.reduce_motion():
		return
	var gain := UIKit.label("+%d" % amount, "HeaderLabel")
	gain.top_level = true
	gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	from.add_child(gain)
	gain.global_position = from.global_position + Vector2(from.size.x * 0.4, from.size.y + FLOAT_RISE)
	var tween := gain.create_tween()
	tween.tween_property(gain, "global_position:y", from.global_position.y + from.size.y, FLOAT_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(gain, "modulate:a", 0.0, FLOAT_SECONDS / 3.0).set_delay(FLOAT_SECONDS * 2.0 / 3.0)
	tween.tween_callback(gain.queue_free)


static func _pivot_at_center(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	node.resized.connect(func() -> void: node.pivot_offset = node.size / 2.0)
