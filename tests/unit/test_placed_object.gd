extends TestCase

const SIDE := 8

var _sprite: PlacedObject


func before_each() -> void:
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, SIDE, SIDE / 2), Color.WHITE)
	_sprite = PlacedObject.new()
	_sprite.texture = ImageTexture.create_from_image(image)
	_sprite.centered = false
	_sprite.position = Vector2(100, 100)


func after_each() -> void:
	_sprite.free()


func test_hits_opaque_pixels_of_the_sprite() -> void:
	assert_true(_sprite.hits(Vector2(102, 101)))


func test_ignores_transparent_pixels_and_outside_points() -> void:
	assert_false(_sprite.hits(Vector2(102, 106)))
	assert_false(_sprite.hits(Vector2(90, 90)))
