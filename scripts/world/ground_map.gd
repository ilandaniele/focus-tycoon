class_name GroundMap
extends RefCounted

enum Kind { NONE, DIRT, COBBLE, PLANKS, STEPPING, SAND, SNOW, LITTER, SOIL, MEADOW, SAVANNA, WATER }

const PATH_KINDS := {
	"path_dirt": Kind.DIRT,
	"path_stone": Kind.COBBLE,
	"path_wood": Kind.PLANKS,
	"path_garden": Kind.STEPPING,
}
const FLOOR_KINDS := {
	"meadow": Kind.MEADOW,
	"farm": Kind.MEADOW,
	"forest": Kind.LITTER,
	"ice": Kind.SNOW,
	"savanna": Kind.SAVANNA,
	"desert": Kind.SAND,
	"water": Kind.WATER,
	"insect": Kind.SOIL,
}
const ENTRANCE_KIND := Kind.COBBLE
const WATER_BED := "water"

var paths: Dictionary = {}
var floors: Dictionary = {}
var streams: Dictionary = {}
var _zones: Dictionary = {}
var _park: ParkModel


func _init(park: ParkModel) -> void:
	_park = park
	for cell in park.entrance_cells():
		paths[cell] = ENTRANCE_KIND
	for uid: String in park.objects:
		var entry: Dictionary = park.objects[uid]
		var item := Config.item(entry["item_id"])
		if item["category"] == "path":
			paths[entry["cell"]] = PATH_KINDS[entry["item_id"]]
		elif item["category"] == "enclosure":
			for cell in park.cells_of(uid):
				floors[cell] = FLOOR_KINDS[item["biome"]]
				_spread(cell, item["biome"])
		elif item.get("bed", "") == WATER_BED:
			streams[entry["cell"]] = true


func coverage() -> Image:
	return _paint(func(cell: Vector2i) -> Color:
		return Color(float(not _park.is_cell_unlocked(cell)), float(paths.has(cell)), float(floors.has(cell)), float(streams.has(cell))), Image.FORMAT_RGBA8)


## Colour each biome lends to the land around its enclosures. Alpha is how strong it is and the colour comes multiplied by it.
func zones() -> Image:
	return _paint(func(cell: Vector2i) -> Color: return _zones.get(cell, Color.TRANSPARENT), Image.FORMAT_RGBA8)


func _spread(from: Vector2i, biome: String) -> void:
	var tuning: Dictionary = Config.economy["biome_zones"]
	if not tuning["tints"].has(biome):
		return
	var tint := Color.html(tuning["tints"][biome])
	var reach := float(tuning["reach"])
	var edge := ceili(reach)
	for x in range(-edge, edge + 1):
		for y in range(-edge, edge + 1):
			var strength := 1.0 - Vector2(x, y).length() / reach
			var cell := from + Vector2i(x, y)
			if strength > _zones.get(cell, Color.TRANSPARENT).a:
				_zones[cell] = Color(tint.r * strength, tint.g * strength, tint.b * strength, strength)


func kinds() -> Image:
	return _paint(func(cell: Vector2i) -> Color:
		return Color8(_nearest_path(cell), floors.get(cell, Kind.NONE), 0))


func _paint(pick: Callable, format: Image.Format = Image.FORMAT_RGB8) -> Image:
	var image := Image.create_empty(_park.map_size, _park.map_size, false, format)
	for x in _park.map_size:
		for y in _park.map_size:
			image.set_pixel(x, y, pick.call(Vector2i(x, y)))
	return image


func _nearest_path(cell: Vector2i) -> int:
	if paths.has(cell):
		return paths[cell]
	for reach: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1)]:
		if paths.has(cell + reach):
			return paths[cell + reach]
	return Kind.NONE
