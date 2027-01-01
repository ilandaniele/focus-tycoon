class_name PlacedObject
extends Sprite2D

const SPIN_FPS := 6.0
const GLOW_SIDE := 128.0
const GLOW_COLOR := Color(1.0, 0.78, 0.4, 0.55)
const SPIN_SHADER := preload("res://shaders/animal.gdshader")

static var _glow: Texture2D

var uid := ""
var size := Vector2i.ONE
var _spinner: FramePlayer


func setup(layer: TileMapLayer, entry: Dictionary) -> void:
	uid = entry["uid"]
	size = entry["size"]
	centered = false
	show_entry(entry)
	flip_h = entry.get("flipped", false)
	place(layer, entry["cell"])
	_add_light(Config.sky["lights"].get(entry["item_id"], []))


func show_entry(entry: Dictionary) -> void:
	show_art(ArtRegistry.entry_key(entry))


func show_art(key: String) -> void:
	texture = ArtRegistry.get_texture(key)
	offset = -ArtRegistry.object_pivot(texture, size)
	var strip := ArtRegistry.spin_strip(key)
	set_process(strip != null)
	if strip != null:
		_spinner = FramePlayer.new(self, SPIN_SHADER)
		_spinner.show(strip, ArtRegistry.SPIN_FRAMES)
		offset = -ArtRegistry.object_pivot(strip, size, ArtRegistry.SPIN_FRAMES)


func _process(delta: float) -> void:
	if not UIKit.reduce_motion():
		_spinner.advance(delta, SPIN_FPS)


func place(layer: TileMapLayer, cell: Vector2i) -> void:
	position = IsoGrid.footprint_center(layer, cell, size)


func height() -> float:
	return -(offset.y + texture.get_image().get_used_rect().position.y)


func hits(world_pos: Vector2) -> bool:
	return is_pixel_opaque(to_local(world_pos))


func _add_light(light: Array) -> void:
	if light.is_empty():
		return
	if _glow == null:
		_glow = SkyView.round_glow(GLOW_COLOR)
	var glow := Sprite2D.new()
	glow.texture = _glow
	glow.position = Vector2(0, -float(light[0]))
	glow.scale = Vector2.ONE * float(light[1])
	glow.z_index = 3
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = paint
	glow.visible = SkyView.is_night()
	glow.add_to_group(SkyView.LIGHTS_GROUP)
	add_child(glow)
