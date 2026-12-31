class_name GrowingPlant
extends Control

const SIDE := 210.0
const SEED_SCALE := 0.3
const GROW_SECONDS := 0.6
const GROW_STEP := 0.01
const HILL_STEPS := 32
const HILLS: Array[Dictionary] = [
	{"color": Color("BFDDA0"), "rise": 66.0, "swing": 26.0, "phase": 0.4},
	{"color": Color("93C77F"), "rise": 22.0, "swing": 14.0, "phase": 3.9},
]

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
	for hill in HILLS:
		_draw_hill(hill)


func _draw_hill(hill: Dictionary) -> void:
	var screen := Rect2(-global_position, get_viewport_rect().size)
	var crest: float = _ground().y - hill["rise"]
	var outline := PackedVector2Array()
	for step in HILL_STEPS + 1:
		var along := float(step) / HILL_STEPS
		outline.append(Vector2(screen.position.x + along * screen.size.x, crest + hill["swing"] * sin(along * TAU + hill["phase"])))
	outline.append_array([screen.end, Vector2(screen.position.x, screen.end.y)])
	draw_colored_polygon(outline, hill["color"])
