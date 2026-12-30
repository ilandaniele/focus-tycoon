extends TestCase

var _sprite: Sprite2D
var _player: FramePlayer
var _front := PlaceholderTexture2D.new()
var _back := PlaceholderTexture2D.new()


func before_each() -> void:
	_sprite = Sprite2D.new()
	_player = FramePlayer.new(_sprite, AnimalActor.ANIMAL_SHADER)
	_player.show(_front, 6)


func after_each() -> void:
	_sprite.free()


func test_the_body_flips_in_the_middle_of_a_turn() -> void:
	_player.face(true)
	_player.advance(FramePlayer.TURN_SECONDS * 0.4, 0.0)
	assert_false(_sprite.flip_h)
	_player.advance(FramePlayer.TURN_SECONDS * 0.2, 0.0)
	assert_true(_sprite.flip_h)


func test_changing_your_mind_keeps_the_side_asked_last() -> void:
	_player.face(true)
	_player.advance(FramePlayer.TURN_SECONDS * 0.6, 0.0)
	_player.face(false)
	_player.advance(FramePlayer.TURN_SECONDS, 0.0)
	assert_false(_sprite.flip_h)


func test_the_view_from_behind_waits_for_the_middle_of_the_turn() -> void:
	_player.turn_to(_back, 12)
	_player.advance(FramePlayer.TURN_SECONDS * 0.4, 0.0)
	assert_eq(_sprite.texture, _front)
	_player.advance(FramePlayer.TURN_SECONDS * 0.2, 0.0)
	assert_eq(_sprite.texture, _back)
	assert_eq(_sprite.hframes, 12)
