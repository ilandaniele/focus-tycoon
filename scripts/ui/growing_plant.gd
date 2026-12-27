class_name GrowingPlant
extends Control

const SIDE := 210.0
const SEED_SCALE := 0.3
const GROW_SECONDS := 0.6
const GROW_STEP := 0.01
const MOUND_COLOR := Color("9CCB86")
const MOUND_FLATNESS := 0.3
const MOUND_RISE := 22.0

var _plant: TextureRect
var _target := Vector2.ONE * SEED_SCALE


static func choose(level: int, session_id: String) -> String:
	var plants: Array = Config.items_in("plant").filter(func(item: Dictionary) -> bool:
		return int(item["unlock_level"]) <= level and int(item["size"][0]) == 1 and Config.required_entitlement(item).is_empty() and Config.gift_number(item) == 0)
	return plants[posmod(hash(session_id), plants.size())]["id"]


func _init(item_id: String) -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := ArtRegistry.item_thumbnail(item_id)
	_plant = UIKit.picture(picture, 0.0)
	_plant.size = picture.get_size() * SIDE / maxf(picture.get_width(), picture.get_height())
	_plant.pivot_offset = Vector2(_plant.size.x / 2.0, _plant.size.y)
	_plant.scale = Vector2.ONE * SEED_SCALE
	add_child(_plant)
	resized.connect(_place)


func fits() -> bool:
	return size.y >= SIDE


func grow(progress: float) -> void:
	var target := Vector2.ONE * snappedf(lerpf(SEED_SCALE, 1.0, clampf(progress, 0.0, 1.0)), GROW_STEP)
	if target == _target:
		return
	_target = target
	if UIKit.reduce_motion() or not is_inside_tree():
		_plant.scale = target
		return
	create_tween().tween_property(_plant, "scale", target, GROW_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


func shown_scale() -> float:
	return _plant.scale.x


func _place() -> void:
	_plant.visible = fits()
	_plant.position = _ground() - _plant.pivot_offset
	queue_redraw()


func _ground() -> Vector2:
	return Vector2(size.x / 2.0, (size.y + SIDE) / 2.0)


func _draw() -> void:
	if not fits():
		return
	draw_set_transform(_ground() - Vector2(0.0, MOUND_RISE), 0.0, Vector2(1.0, MOUND_FLATNESS))
	draw_circle(Vector2.ZERO, SIDE * 0.55, MOUND_COLOR, true, -1.0, true)
