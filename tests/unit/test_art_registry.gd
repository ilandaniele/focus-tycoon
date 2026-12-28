extends TestCase

const OPTIONAL_ANIMATIONS: Array[String] = ["eat"]
const MAX_ANIMAL_TEXTURE_MB := 180.0
const MAX_SMALL_PHONE_TEXTURE_MB := 80.0
const GIBIBYTE := 1024 * 1024 * 1024


func _items() -> Array:
	return Config.catalog.values()


func test_every_catalog_item_has_a_trimmed_texture() -> void:
	for item: Dictionary in _items():
		var texture := ArtRegistry.get_texture(ArtRegistry.item_key(item["id"]))
		assert_true(texture != null, "texture for %s" % item["id"])
		if item["category"] == "path":
			assert_eq(texture.get_size(), Vector2(128, 64), item["id"])
		else:
			_assert_trimmed(texture.get_image(), item["id"])


func _assert_trimmed(image: Image, id: String) -> void:
	var used := image.get_used_rect()
	assert_true(used.position.y <= 1, "%s has empty rows on top" % id)
	assert_true(used.position.x <= 1 or image.get_width() - used.end.x <= 1, "%s has empty sides" % id)


func test_every_species_still_matches_its_animation_frame() -> void:
	for species_id: String in Config.species:
		var key := "animals/" + species_id
		assert_eq(ArtRegistry.get_texture(key).get_size(), ArtRegistry.frame_size(ArtRegistry.animation(key, "idle"), "idle"), species_id)


func test_animal_sheets_stay_inside_the_mobile_budget() -> void:
	var megabytes := _all_strips_mb()
	assert_true(megabytes < MAX_ANIMAL_TEXTURE_MB, "%.1f MB" % megabytes)
	var shrink := ArtRegistry.strip_shrink(2 * GIBIBYTE)
	assert_true(megabytes / (shrink * shrink) < MAX_SMALL_PHONE_TEXTURE_MB, "small phone")


func test_only_small_phones_get_half_resolution_strips() -> void:
	assert_eq(ArtRegistry.strip_shrink(2 * GIBIBYTE), 2)
	assert_eq(ArtRegistry.strip_shrink(6 * GIBIBYTE), 1)
	assert_eq(ArtRegistry.strip_shrink(-1), 1, "unknown memory")


func test_half_resolution_keeps_the_size_on_screen() -> void:
	var full := ArtRegistry._load_asset("animals/fox_walk")
	var half := ArtRegistry._load_asset("animals/fox_walk", 2)
	assert_eq(half.get_size(), full.get_size())
	assert_eq(half.get_image().get_width() * 2, full.get_image().get_width())


func _all_strips_mb() -> float:
	var bytes := 0
	for species_id: String in Config.species:
		for anim: String in ArtRegistry.ANIMATION_FRAMES:
			var strip := ArtRegistry.animation("animals/" + species_id, anim)
			if strip == null:
				continue
			var size := strip.get_image().get_size()
			bytes += size.x * size.y * 4
	return bytes / 1048576.0


func test_every_species_has_idle_and_walk_strips() -> void:
	for species_id: String in Config.species:
		_assert_strips("animals/" + species_id)


func test_every_visitor_has_idle_and_walk_strips() -> void:
	for variant: String in Config.economy["visitors"]["variants"]:
		_assert_strips("visitors/" + variant)


func _assert_strips(art_key: String) -> void:
	var frame := ArtRegistry.get_texture(art_key).get_size()
	for anim: String in ArtRegistry.ANIMATION_FRAMES:
		var strip := ArtRegistry.animation(art_key, anim)
		if strip == null:
			assert_true(OPTIONAL_ANIMATIONS.has(anim), "%s %s" % [art_key, anim])
			continue
		assert_eq(ArtRegistry.frame_size(strip, anim), frame, "%s %s" % [art_key, anim])
		assert_eq(strip.get_image().get_width() % (int(ArtRegistry.ANIMATION_FRAMES[anim]) * ArtRegistry.ASSET_SCALE), 0, "%s %s" % [art_key, anim])


func test_missing_animation_is_null() -> void:
	assert_eq(ArtRegistry.animation("animals/rabbit", "dance"), null)


func test_animal_pivot_is_frame_foot_center() -> void:
	assert_eq(ArtRegistry.animal_pivot(Vector2(96, 96)), Vector2(48, 96 - ArtRegistry.FOOT_MARGIN))


func test_terrain_and_marker_keys_exist() -> void:
	for key in ["paths/path_dirt", "paths/path_stone", "terrain/grid_ok"]:
		assert_eq(ArtRegistry.get_texture(key).get_size(), Vector2(128, 64), key)
	for key in ["ui/mark_ok", "ui/mark_bad", "fx/shadow", "fx/ripple", "fx/heart"]:
		assert_true(ArtRegistry.get_texture(key) != null, key)


func test_textures_are_cached() -> void:
	assert_true(ArtRegistry.get_texture("paths/path_dirt") == ArtRegistry.get_texture("paths/path_dirt"))


func test_unknown_key_is_null_without_crash() -> void:
	assert_true(ArtRegistry.get_texture("nothing/here") == null)


func test_tiles_are_not_blank() -> void:
	var image := ArtRegistry.get_texture("paths/path_dirt").get_image()
	assert_true(image.get_pixel(image.get_width() / 2, image.get_height() / 2).a > 0.99)
	assert_true(image.get_pixel(0, 0).a < 0.01)


func test_rendered_assets_keep_extra_pixels_at_logical_size() -> void:
	var texture := ArtRegistry.get_texture("objects/tree_oak")
	assert_eq(texture.get_image().get_size(), Vector2i(texture.get_size()) * ArtRegistry.ASSET_SCALE)


func test_object_pivot_is_base_center() -> void:
	var tree := ArtRegistry.get_texture("objects/tree_oak")
	assert_eq(ArtRegistry.object_pivot(tree, Vector2i.ONE), tree.get_size() * Vector2(0.5, 1.0) - Vector2(0, 32))
	var enclosure := ArtRegistry.get_texture("objects/enclosure_meadow")
	assert_eq(ArtRegistry.object_pivot(enclosure, Vector2i(3, 3)), enclosure.get_size() * Vector2(0.5, 1.0) - Vector2(0, 96))


func test_beds_use_one_texture_with_a_tile_per_key() -> void:
	var tile_set := BedTiles.build()
	assert_eq(tile_set.get_source_count(), 1)
	assert_eq((tile_set.get_source(BedTiles.SOURCE_ID) as TileSetAtlasSource).get_tiles_count(), BedTiles.keys().size())
	assert_eq(tile_set.tile_shape, TileSet.TILE_SHAPE_ISOMETRIC)
	assert_eq(tile_set.tile_size, Vector2i(128, 64) * ArtRegistry.ASSET_SCALE)
	assert_true(BedTiles.keys().has("beds/soil_15"))


func test_every_ui_svg_has_rendered_png() -> void:
	for file_name in DirAccess.get_files_at("res://art/ui"):
		if file_name.get_extension() == "svg":
			var png := "res://assets/ui/%s.png" % file_name.get_basename()
			assert_true(FileAccess.file_exists(png), "run tools/render_art.gd for " + file_name)


func test_thumbnails_are_small_and_do_not_load_the_full_art() -> void:
	ArtRegistry._cache.clear()
	for thumbnail in [ArtRegistry.item_thumbnail("jungle_giant"), ArtRegistry.species_thumbnail("elephant")]:
		assert_true(maxi(thumbnail.get_width(), thumbnail.get_height()) <= ArtRegistry.THUMBNAIL_SIDE)
	assert_false(ArtRegistry._cache.has("objects/jungle_giant"))
	assert_false(ArtRegistry._cache.has("animals/elephant"))
