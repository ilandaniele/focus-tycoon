class_name SkyFlock
extends Node2D

const HEIGHT_Z := 20
const WAIT_SECONDS := Vector2(2.0, 7.0)

var _area := Rect2()
var _kinds: Array[String] = []
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	z_index = HEIGHT_Z
	_rng.randomize()


func refresh(area: Rect2, park: ParkModel) -> void:
	_area = area
	var biomes := park.objects.values().map(func(entry: Dictionary) -> String: return Config.item(entry["item_id"]).get("biome", ""))
	_kinds = SkyLife.kinds(Config.sky_birds, biomes)


func _process(delta: float) -> void:
	if UIKit.reduce_motion() or GameState.settings.get("battery_saver", false):
		_clear()
		return
	_wait -= delta
	if _wait <= 0.0 and get_child_count() < int(Config.sky_birds["most"]):
		_wait = _rng.randf_range(WAIT_SECONDS.x, WAIT_SECONDS.y)
		_send(_kinds[_rng.randi() % _kinds.size()])


func _send(bird: String) -> void:
	var flyer := SkyBird.new()
	add_child(flyer)
	flyer.setup(bird, Config.sky_birds["birds"][bird], SkyLife.route(_area, _rng))


func _clear() -> void:
	for flyer: Node in get_children():
		flyer.queue_free()
