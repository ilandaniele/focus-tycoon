extends TestCase


func test_gate_arch_is_mirrored_to_cross_the_entrance_path() -> void:
	var layer := TileMapLayer.new()
	layer.tile_set = ArtRegistry.build_tileset()
	var props := WildProps.new()
	GameState.reset_for_tests("user://test_wild_props/", FakeClock.new())
	props.paint(layer, GameState.park)
	var gate: Sprite2D = props.get_child(0)
	assert_eq(gate.texture, ArtRegistry.get_texture(Scenery.GATE_PROP))
	assert_true(gate.flip_h)
	props.free()
	layer.free()
