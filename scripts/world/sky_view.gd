class_name SkyView
extends Node2D

const LIGHTS_GROUP := "night_lights"
const REFRESH_SECONDS := 20.0
const TURN_SECONDS := 2.5
const CLOUD_COUNT := 5
const CLOUD_SPEED := 26.0
const CLOUD_SCALE := Vector2(5.2, 2.6)
const CLOUD_COLOR := Color(0.16, 0.2, 0.36, 0.26)
const SHADE_Z := 15
const RAIN_Z := 25
const RAIN_DROPS := 130
const RAIN_FALL := Vector2(-90.0, 900.0)
const RAIN_COLOR := Color(0.82, 0.9, 1.0, 0.55)
const DROP_SIZE := Vector2i(2, 18)

var _open_sky: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
var _shade := CanvasModulate.new()
var _clouds := Node2D.new()
var _rain := CPUParticles2D.new()
var _area := Rect2()
var _camera: Camera2D
var _wait := 0.0


static func hour() -> float:
	return DaySky.hour_of(GameState.now(), GameState.clock.tz_offset_seconds())


## The first steps always happen on a clear day.
static func is_enabled() -> bool:
	return GameState.progress["tutorial_done"] and GameState.settings.get("sky_cycle", true)


static func is_night() -> bool:
	return is_enabled() and DaySky.is_night(Config.sky, hour())


static func weather() -> String:
	return DaySky.weather(Config.sky, GameState.today(), hour()) if is_enabled() else DaySky.CLEAR


static func shade() -> Color:
	if not is_enabled():
		return Color.WHITE
	return DaySky.tint(Config.sky, hour()) * Color.html(Config.sky["weather_tints"][weather()])


static func round_glow(color: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([color, Color(color, color.a * 0.45), Color(color, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


func setup(camera: Camera2D) -> void:
	_camera = camera
	add_child(_shade)
	_clouds.z_index = SHADE_Z
	add_child(_clouds)
	_setup_rain()
	GameState.settings_changed.connect(func(_key: String) -> void: refresh())
	refresh()
	_paint(shade())


func cover(area: Rect2) -> void:
	_area = area
	for cloud: Node in _clouds.get_children():
		cloud.queue_free()
	var texture := round_glow(CLOUD_COLOR)
	for index in CLOUD_COUNT:
		var cloud := Sprite2D.new()
		cloud.texture = texture
		cloud.scale = CLOUD_SCALE * randf_range(0.8, 1.3)
		cloud.position = area.position + area.size * Vector2(randf(), (index + 0.5) / CLOUD_COUNT)
		_clouds.add_child(cloud)


func refresh() -> void:
	_wait = REFRESH_SECONDS
	var moves: bool = not UIKit.reduce_motion() and not GameState.settings.get("battery_saver", false)
	_clouds.visible = moves and weather() == "clouds"
	_rain.emitting = moves and weather() == "rain"
	_rain.visible = _rain.emitting
	if is_inside_tree():
		get_tree().call_group(LIGHTS_GROUP, "set_visible", is_night())
		create_tween().tween_method(_paint, _shade.color, shade(), TURN_SECONDS)


func _paint(color: Color) -> void:
	_shade.color = color
	RenderingServer.set_default_clear_color(_open_sky * color)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		refresh()
	if _clouds.visible:
		for cloud: Node2D in _clouds.get_children():
			cloud.position.x = _area.position.x + fposmod(cloud.position.x - _area.position.x + CLOUD_SPEED * delta, _area.size.x)
	if _rain.emitting:
		var seen := get_viewport_rect().size / _camera.zoom
		_rain.position = _camera.position - Vector2(0, seen.y / 2.0)
		_rain.emission_rect_extents = Vector2(seen.x * 0.6, 10.0)
		_rain.lifetime = seen.y / RAIN_FALL.y


func _setup_rain() -> void:
	_rain.emitting = false
	_rain.amount = RAIN_DROPS
	_rain.z_index = RAIN_Z
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.direction = RAIN_FALL
	_rain.spread = 0.0
	_rain.gravity = Vector2.ZERO
	_rain.initial_velocity_min = RAIN_FALL.length()
	_rain.initial_velocity_max = RAIN_FALL.length() * 1.15
	_rain.particle_flag_align_y = true
	_rain.color = RAIN_COLOR
	var drop := Image.create_empty(DROP_SIZE.x, DROP_SIZE.y, false, Image.FORMAT_RGBA8)
	drop.fill(Color.WHITE)
	_rain.texture = ImageTexture.create_from_image(drop)
	add_child(_rain)
