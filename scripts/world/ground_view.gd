class_name GroundView
extends Node2D

const SHADER := preload("res://shaders/ground.gdshader")
const ASSET_DIR := "res://assets/ground/"
const LAYER_NAMES: Array[String] = ["grass", "dirt", "cobble", "planks", "stepping", "sand", "snow", "litter", "soil"]

static var _layers: Texture2DArray

var _bounds := Rect2()


static func texture(texture_name: String) -> Texture2D:
	return load("%s%s.png" % [ASSET_DIR, texture_name])


static func _shared_layers() -> Texture2DArray:
	if _layers == null:
		var images: Array[Image] = []
		for layer_name in LAYER_NAMES:
			images.append(_mipmapped(layer_name))
		_layers = Texture2DArray.new()
		_layers.create_from_images(images)
	return _layers


static func _mipmapped(texture_name: String) -> Image:
	var image := texture(texture_name).get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	return image


func _ready() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("layers", _shared_layers())
	paint.set_shader_parameter("variation", ImageTexture.create_from_image(_mipmapped("variation")))
	material = paint


func refresh(layer: TileMapLayer, park: ParkModel, map: GroundMap) -> void:
	var paint: ShaderMaterial = material
	paint.set_shader_parameter("coverage", ImageTexture.create_from_image(map.coverage()))
	paint.set_shader_parameter("kinds", ImageTexture.create_from_image(map.kinds()))
	paint.set_shader_parameter("zones", ImageTexture.create_from_image(map.zones()))
	paint.set_shader_parameter("origin", layer.map_to_local(Vector2i.ZERO))
	paint.set_shader_parameter("map_size", float(park.map_size))
	paint.set_shader_parameter("soft_floors", float(GameState.settings["park_style"] == "forest"))
	_bounds = IsoGrid.map_rect(layer, park.map_size)
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(IsoGrid.diamond(_bounds), Color.WHITE)
