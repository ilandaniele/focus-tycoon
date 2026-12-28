class_name Scenery
extends RefCounted

const OPEN_COVER := {
	"cover/tuft": 6,
	"cover/tuft_small": 6,
	"cover/clover": 3,
	"cover/daisies": 2,
	"cover/buttercups": 2,
	"cover/bluebells": 1,
	"cover/pebbles": 1,
}
const WILD_COVER := {
	"cover/tuft": 5,
	"cover/tuft_tall": 5,
	"cover/clover": 3,
	"cover/pebbles": 2,
	"cover/toadstools": 1,
}
const COVER_CHANCES := {"open": 0.34, "path": 0.75, "wild": 0.6}
const MAX_COVER := 2
const COVER_SPREAD := 0.38
const TALL_PROPS := {
	"objects/tree_pine": 4,
	"objects/tree_oak": 3,
	"scenery/pine_tall": 3,
	"scenery/pine_small": 2,
	"scenery/tree_round": 3,
	"scenery/tree_twisted": 2,
}
const LOW_PROPS := {
	"objects/fern": 2,
	"objects/bush_flower": 1,
	"scenery/rock_outcrop": 2,
	"scenery/standing_stone": 1,
	"scenery/pebble_patch": 2,
	"scenery/stump_mushrooms": 1,
}
const GATE_PROP := "scenery/park_gate"
const PROP_CHANCE := 0.45
const TALL_SHARE := 0.6
const PROP_TINT := Color(0.86, 0.92, 0.86)

enum Roll { PROP, PROP_KIND, PROP_PICK, COVER }


static func cover_keys() -> Array[String]:
	var keys: Array[String] = []
	keys.append_array(OPEN_COVER.keys())
	for key: String in WILD_COVER:
		if not keys.has(key):
			keys.append(key)
	return keys


static func cover_pieces(cell: Vector2i, unlocked: bool, beside_path: bool) -> Array[Dictionary]:
	var chance: float = COVER_CHANCES["wild"]
	if unlocked:
		chance = COVER_CHANCES["path"] if beside_path else COVER_CHANCES["open"]
	var pieces: Array[Dictionary] = []
	for index in MAX_COVER:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([cell.x, cell.y, Roll.COVER, index])
		if rng.randf() >= chance:
			continue
		var across := rng.randf_range(-COVER_SPREAD, COVER_SPREAD)
		var along := rng.randf_range(-COVER_SPREAD, COVER_SPREAD)
		pieces.append({
			"key": _pick(OPEN_COVER if unlocked else WILD_COVER, rng.randf()),
			"offset": Vector2(across - along, (across + along) / 2.0) * IsoGrid.TILE.x / 2.0,
			"tint": Color.WHITE if unlocked else PROP_TINT,
		})
	return pieces


static func prop_key(cell: Vector2i, near_open_ground: bool) -> String:
	if _roll(cell, Roll.PROP) >= PROP_CHANCE:
		return ""
	var tall := not near_open_ground and _roll(cell, Roll.PROP_KIND) < TALL_SHARE
	return _pick(TALL_PROPS if tall else LOW_PROPS, _roll(cell, Roll.PROP_PICK))


static func _roll(cell: Vector2i, salt: Roll) -> float:
	return float(hash([cell.x, cell.y, salt]) % 10000) / 10000.0


static func _pick(weights: Dictionary, roll: float) -> String:
	var total := 0
	for weight: int in weights.values():
		total += weight
	var threshold := roll * total
	for key: String in weights:
		threshold -= weights[key]
		if threshold < 0.0:
			return key
	return weights.keys().back()
