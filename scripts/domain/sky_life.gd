class_name SkyLife
extends RefCounted


## Birds that fly over the park, chosen by the kinds of enclosure it has.
static func kinds(config: Dictionary, biomes: Array) -> Array[String]:
	var found: Array[String] = []
	found.assign(config["everywhere"])
	for biome: String in biomes:
		for bird: String in config["by_biome"].get(biome, []):
			if not found.has(bird):
				found.append(bird)
	return found


## Where a bird comes in and goes out: always along one of the two diagonals of the map, which is how the birds are drawn.
static func route(area: Rect2, rng: RandomNumberGenerator) -> Array[Vector2]:
	var heading := Vector2(rng.randi_range(0, 1) * 2 - 1, (rng.randi_range(0, 1) * 2 - 1) * 0.5)
	var middle := area.position + area.size * Vector2(rng.randf_range(0.25, 0.75), rng.randf_range(0.25, 0.75))
	var reach := area.size.x * 0.5
	return [middle - heading * reach, middle + heading * reach]
