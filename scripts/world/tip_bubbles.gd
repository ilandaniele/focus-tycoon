class_name TipBubbles
extends Node

const MOST := 3
const RISE := 104.0
const TOUCH_RADIUS := 46.0
const BOB_PX := 6.0
const BOB_SECONDS := 0.7
const COIN_SIDE := 44.0

var _crowd: VisitorCrowd
var _bubbles: Array[Node2D] = []
var _wait := 0.0


func setup(crowd: VisitorCrowd) -> void:
	_crowd = crowd
	_rest()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_rest()
	_bubbles = _bubbles.filter(is_instance_valid)
	if GameState.progress["tutorial_done"] and _bubbles.size() < mini(MOST, Economy.tips_left()):
		offer()


func offer() -> void:
	var free := _crowd.visitors().filter(func(visitor: VisitorActor) -> bool: return not visitor.has_node("Tip"))
	if not free.is_empty():
		_bubbles.append(_bubble(free.pick_random()))


## Takes the coins of the bubble under a tap. False when there was none.
func collect_at(world_pos: Vector2) -> bool:
	for bubble in _bubbles:
		if is_instance_valid(bubble) and not bubble.is_queued_for_deletion() and bubble.global_position.distance_to(world_pos) <= TOUCH_RADIUS:
			WorldFx.rise(bubble.get_parent(), "ui/icon_coins", RISE, COIN_SIDE)
			bubble.queue_free()
			AudioService.play_sfx("coin")
			Economy.collect_tip()
			return true
	return false


func _rest() -> void:
	var span: Array = Config.economy["tips"]["every_seconds"]
	_wait = randf_range(float(span[0]), float(span[1]))


func _bubble(visitor: VisitorActor) -> Node2D:
	var bubble := Sprite2D.new()
	bubble.name = "Tip"
	bubble.texture = ArtRegistry.get_texture("fx/tip")
	bubble.position = Vector2(0, -RISE)
	bubble.z_index = 12
	visitor.add_child(bubble)
	var leave := bubble.create_tween()
	leave.tween_interval(float(Config.economy["tips"]["stays_seconds"]))
	leave.tween_property(bubble, "modulate:a", 0.0, 0.4)
	leave.tween_callback(bubble.queue_free)
	if not UIKit.reduce_motion():
		WorldFx.pop(bubble)
		var bob := bubble.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(bubble, "position:y", -RISE - BOB_PX, BOB_SECONDS)
		bob.tween_property(bubble, "position:y", -RISE, BOB_SECONDS)
	return bubble
