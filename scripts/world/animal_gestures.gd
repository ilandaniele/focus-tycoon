class_name AnimalGestures
extends RefCounted

const BY_MOVES := {"walk": [], "hop": [], "swim": ["dive"], "fly": []}
const HOP_HEIGHT := 14.0
const HOP_SECONDS := 0.16
const DIVE_DEPTH := 7.0
const DIVE_ALPHA := 0.3
const DIVE_SECONDS := 0.4


static func play(gesture: String, sprite: Sprite2D) -> Tween:
	var tween := sprite.create_tween()
	match gesture:
		"hop":
			_hop(tween, sprite)
		"dive":
			_dive(tween, sprite)
	return tween


static func _hop(tween: Tween, sprite: Sprite2D) -> void:
	var rest := sprite.position.y
	for jump in 2:
		tween.tween_property(sprite, "position:y", rest - HOP_HEIGHT, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(sprite, "position:y", rest, HOP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


static func _dive(tween: Tween, sprite: Sprite2D) -> void:
	var rest := sprite.position.y
	tween.tween_property(sprite, "position:y", rest + DIVE_DEPTH, DIVE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(sprite, "self_modulate:a", DIVE_ALPHA, DIVE_SECONDS)
	tween.tween_interval(DIVE_SECONDS)
	tween.tween_property(sprite, "position:y", rest, DIVE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "self_modulate:a", 1.0, DIVE_SECONDS)
