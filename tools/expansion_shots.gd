extends SceneTree

const OUT := "res://assets/scenery/%s.png"
const FRAME := Vector2i(512, 384)
const VIEW_CELLS := 31.0
const SETTLE_SECONDS := 1.0
const SEED := 11
const FILL_RATIO := 0.3
const SKIPPED: Array[String] = ["path"]
const DEMO_SAVE := "user://expansion_shots/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var state := root.get_node("GameState")
	state.reset_for_tests(DEMO_SAVE, load("res://tests/helpers/fake_clock.gd").new())
	var stage := SubViewport.new()
	stage.size = FRAME
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	for expansion: Dictionary in root.get_node("Config").expansions:
		await _shoot(stage, state, expansion)
	quit()


func _shoot(stage: SubViewport, state: Node, expansion: Dictionary) -> void:
	var size := int(expansion["size"])
	state.park = _planted_park(state.park.map_size, size)
	var world: Node2D = load("res://scenes/world/park_world.tscn").instantiate()
	stage.add_child(world)
	var camera: Camera2D = world.get_node("Camera2D")
	var ground: TileMapLayer = world.get_node("Ground")
	var first: Vector2i = Vector2i.ONE * ((state.park.map_size - size) / 2)
	camera.position = (ground.map_to_local(first) + ground.map_to_local(first + Vector2i.ONE * (size - 1))) / 2.0
	camera.zoom = Vector2.ONE * (FRAME.x / (VIEW_CELLS * ground.tile_set.tile_size.x))
	await create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT % expansion["id"]))
	world.free()


func _planted_park(map_size: int, unlocked: int) -> RefCounted:
	var park: RefCounted = load("res://scripts/domain/park_model.gd").new(map_size, unlocked)
	var items: Array = root.get_node("Config").catalog.values().filter(func(item: Dictionary) -> bool: return item["category"] not in SKIPPED)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var margin := (map_size - unlocked) / 2
	for index in roundi(unlocked * unlocked * FILL_RATIO):
		var item: Dictionary = items[rng.randi_range(0, items.size() - 1)]
		var size := Vector2i(int(item["size"][0]), int(item["size"][1]))
		park.place("s_%d" % index, item["id"], size, Vector2i(margin + rng.randi_range(0, unlocked - 1), margin + rng.randi_range(0, unlocked - 1)))
	return park
