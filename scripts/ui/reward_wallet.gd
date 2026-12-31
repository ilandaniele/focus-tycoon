class_name RewardWallet
extends HBoxContainer

const RESOURCES: Array[String] = ["coins", "nature"]
const PIECES := 9
const PIECE_SIDE := 44.0
const SPREAD := 120.0
const SCATTER_SECONDS := 0.22
const FLIGHT_SECONDS := 0.45
const STAGGER_SECONDS := 0.05

var _pills: Dictionary = {}


func _init(pending: Dictionary) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	for resource in RESOURCES:
		var pill := UIKit.resource_pill(resource, Economy.balance(resource) - int(pending.get(resource, 0)))
		pill.theme_type_variation = "WalletPill"
		pill.set_meta("value", Economy.balance(resource) - int(pending.get(resource, 0)))
		_pills[resource] = pill
		add_child(pill)


func receive(gains: Dictionary, from: Control) -> void:
	for resource: String in _pills:
		if int(gains.get(resource, 0)) <= 0:
			continue
		if UIKit.reduce_motion():
			_land(resource)
			continue
		for index in mini(PIECES, int(gains[resource])):
			_fly(resource, from, index)
		get_tree().create_timer(SCATTER_SECONDS + FLIGHT_SECONDS).timeout.connect(_land.bind(resource))


func _land(resource: String) -> void:
	if not is_inside_tree():
		return
	AudioService.play_sfx("coin")
	UIKit.set_pill_value(_pills[resource], Economy.balance(resource))


func _fly(resource: String, from: Control, index: int) -> void:
	var piece := UIKit.icon_rect(resource, PIECE_SIDE)
	piece.top_level = true
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(piece)
	piece.size = Vector2.ONE * PIECE_SIDE
	piece.global_position = from.get_global_rect().get_center() - piece.size / 2.0
	var scattered := piece.global_position + Vector2.from_angle(randf() * TAU) * randf_range(0.4, 1.0) * SPREAD
	var target: Vector2 = _pills[resource].get_global_rect().get_center() - piece.size / 2.0
	var tween := piece.create_tween()
	tween.tween_property(piece, "global_position", scattered, SCATTER_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(piece, "global_position", target, FLIGHT_SECONDS).set_delay(index * STAGGER_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(piece.queue_free)
