class_name AnimalGestures
extends RefCounted

const BY_MOVES := {
	"walk": ["hop", "look", "nibble", "nap"],
	"hop": ["hop", "look", "nibble", "nap"],
	"swim": ["dive", "look"],
	"fly": ["look"],
}
const HOP_HEIGHT := 14.0
const HOP_SECONDS := 0.16
const LOOK_SECONDS := 0.55
const NIBBLE_RADIANS := 0.16
const NIBBLE_SECONDS := 0.22
const NAP_SQUASH := Vector2(1.05, 0.86)
const NAP_FALL_SECONDS := 0.45
const DIVE_DEPTH := 7.0
const DIVE_ALPHA := 0.3
const DIVE_SECONDS := 0.4


static func play(gesture: String, sprite: Sprite2D, pause: float) -> Tween:
	var tween := sprite.create_tween()
	match gesture:
		"hop":
			_hop(tween, sprite)
		"look":
			_look(tween, sprite)
		"nibble":
			_nibble(tween, sprite)
		"nap":
			_nap(tween, sprite, pause)
		"dive":
			_dive(tween, sprite)
	return tween


static func _hop(tween: Tween, sprite: Sprite2D) -> void:
	var rest := sprite.position.y
	for jump in 2:
		tween.tween_property(sprite, "position:y", rest - HOP_HEIGHT, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(sprite, "position:y", rest, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


static func _look(tween: Tween, sprite: Sprite2D) -> void:
	var facing := sprite.flip_h
	tween.tween_property(sprite, "flip_h", not facing, 0.0).set_delay(LOOK_SECONDS / 2.0)
	tween.tween_property(sprite, "flip_h", facing, 0.0).set_delay(LOOK_SECONDS)


static func _nibble(tween: Tween, sprite: Sprite2D) -> void:
	var lean := -NIBBLE_RADIANS if sprite.flip_h else NIBBLE_RADIANS
	for bite in 2:
		tween.tween_property(sprite, "rotation", lean, NIBBLE_SECONDS).set_trans(Tween.TRANS_SINE)
		tween.tween_property(sprite, "rotation", lean * 0.4, NIBBLE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "rotation", 0.0, NIBBLE_SECONDS).set_trans(Tween.TRANS_SINE)


static func _nap(tween: Tween, sprite: Sprite2D, pause: float) -> void:
	var rest := sprite.scale
	tween.tween_property(sprite, "scale", rest * NAP_SQUASH, NAP_FALL_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(maxf(pause - NAP_FALL_SECONDS * 2.0, 0.0))
	tween.tween_property(sprite, "scale", rest, NAP_FALL_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _dive(tween: Tween, sprite: Sprite2D) -> void:
	var rest := sprite.position.y
	tween.tween_property(sprite, "position:y", rest + DIVE_DEPTH, DIVE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(sprite, "self_modulate:a", DIVE_ALPHA, DIVE_SECONDS)
	tween.tween_interval(DIVE_SECONDS)
	tween.tween_property(sprite, "position:y", rest, DIVE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "self_modulate:a", 1.0, DIVE_SECONDS)
