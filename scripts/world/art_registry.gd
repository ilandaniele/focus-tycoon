class_name ArtRegistry
extends RefCounted

const ASSET_DIR := "res://assets/"
const ASSET_SCALE := 2
const THUMBNAIL_SIDE := 192
const OBJECT_CANVAS := {
	Vector2i(1, 1): Vector2i(128, 160),
	Vector2i(2, 2): Vector2i(256, 256),
	Vector2i(3, 3): Vector2i(384, 320),
	Vector2i(4, 4): Vector2i(512, 384),
}
const ANIMAL_CANVAS := Vector2i(96, 96)
const ANIMATION_FRAMES := {"idle": 6, "walk": 12, "walk_away": 12, "eat": 6}
const SPIN_FRAMES := 10
const BASE_ANIMATIONS: Array[String] = ["idle", "walk"]
const DETAIL_MEMORY_BYTES := 3 * 1024 * 1024 * 1024
const FOOT_MARGIN := 20.0
const DEFAULT_ANIMAL_COLOR := Color("C9A27E")

static var _cache: Dictionary = {}

static func get_texture(key: String) -> Texture2D:
	if not _cache.has(key):
		var texture := _load_asset(key)
		if texture == null:
			texture = _generate(key)
		if texture == null:
			push_error("no art for key: %s" % key)
			return null
		_cache[key] = texture
	return _cache[key]

static func item_thumbnail(item_id: String) -> Texture2D:
	return art_thumbnail(item_key(item_id))

static func species_thumbnail(species_id: String) -> Texture2D:
	return art_thumbnail("animals/" + species_id)

static func art_thumbnail(art_key: String) -> Texture2D:
	var key := "thumbnail/" + art_key
	if not _cache.has(key):
		var image := _load_image(art_key)
		if image == null:
			image = get_texture(art_key).get_image()
		image = image.get_region(image.get_used_rect())
		var shrink := float(THUMBNAIL_SIDE) / maxi(image.get_width(), image.get_height())
		if shrink < 1.0:
			image.resize(maxi(1, roundi(image.get_width() * shrink)), maxi(1, roundi(image.get_height() * shrink)), Image.INTERPOLATE_LANCZOS)
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]

static func item_key(item_id: String) -> String:
	return ("paths/" if is_path(item_id) else "objects/") + item_id

static func entry_key(entry: Dictionary) -> String:
	var level := int(entry.get("level", 1))
	return item_key(entry["item_id"]) if level == 1 else "%s_%d" % [item_key(entry["item_id"]), level]

## A strip with the turning frames of an object, or null when nothing in it turns.
static func spin_strip(art_key: String) -> Texture2D:
	var key := art_key + "_spin"
	return get_texture(key) if ResourceLoader.exists("%s%s.png" % [ASSET_DIR, key]) else null

static func joined_key(item_id: String, mask: int) -> String:
	return item_key(item_id) if mask == 0 else "%s_%d" % [item_key(item_id), mask]

static func is_path(item_id: String) -> bool:
	return Config.item(item_id).get("category", "") == "path"

static func canvas_size(size: Vector2i) -> Vector2i:
	if OBJECT_CANVAS.has(size):
		return OBJECT_CANVAS[size]
	var span := size.x + size.y
	return Vector2i(span * 64, span * 32 + 128)

static func object_pivot(texture: Texture2D, size: Vector2i, frames: int = 1) -> Vector2:
	return Vector2(texture.get_width() / 2.0 / frames, texture.get_height() - (size.x + size.y) * 16.0)

static func animal_pivot(frame: Vector2) -> Vector2:
	return Vector2(frame.x / 2.0, frame.y - FOOT_MARGIN)

static func frame_size(strip: Texture2D, anim: String) -> Vector2:
	return Vector2(strip.get_width() / float(ANIMATION_FRAMES[anim]), strip.get_height())

## Phones with little memory get the animation strips at half resolution.
static func strip_shrink(memory_bytes: int = OS.get_memory_info()["physical"]) -> int:
	return 2 if memory_bytes > 0 and memory_bytes < DETAIL_MEMORY_BYTES else 1

static func animation(art_key: String, anim: String) -> Texture2D:
	var key := "%s_%s" % [art_key, anim]
	if not _cache.has(key):
		_cache[key] = _load_asset(key, strip_shrink())
	return _cache[key]

static func _load_asset(key: String, shrink: int = 1) -> Texture2D:
	var image := _load_image(key)
	if image == null:
		return null
	var size := image.get_size() / ASSET_SCALE
	if shrink > 1:
		image.resize(image.get_width() / shrink, image.get_height() / shrink, Image.INTERPOLATE_BILINEAR)
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(size)
	return texture

static func _load_image(key: String) -> Image:
	var path := "%s%s.png" % [ASSET_DIR, key]
	return (load(path) as Texture2D).get_image() if ResourceLoader.exists(path) else null

static func _generate(key: String) -> Texture2D:
	var parts := key.split("/", true, 1)
	var id := parts[1] if parts.size() > 1 else ""
	var image: Image
	match parts[0]:
		"terrain":
			image = PlaceholderArt.terrain(id)
		"paths":
			image = PlaceholderArt.path(id)
		"objects":
			image = _object_image(id)
		"animals":
			image = _animal_image(id)
		"ui":
			image = PlaceholderArt.mark(id == "mark_ok")
		"fx":
			image = PlaceholderArt.shadow()
	return ImageTexture.create_from_image(image) if image != null else null

static func _object_image(item_id: String) -> Image:
	var item := Config.item(item_id)
	var size := IsoGrid.size_of(item)
	return PlaceholderArt.object(item_id, item, size, canvas_size(size))

static func _animal_image(species_id: String) -> Image:
	var species: Dictionary = Config.species.get(species_id, {})
	var color := Color.html(species["color"]) if species.has("color") else DEFAULT_ANIMAL_COLOR
	return PlaceholderAnimals.draw(species_id, color, ANIMAL_CANVAS, FOOT_MARGIN)
