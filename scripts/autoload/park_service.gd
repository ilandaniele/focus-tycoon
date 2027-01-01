extends Node

signal object_placed(uid: String)
signal object_moved(uid: String)
signal object_removed(uid: String)
signal object_resized(uid: String)
signal object_upgraded(uid: String)
signal animal_adopted(uid: String)
signal animal_renamed(uid: String)
signal park_expanded(size: int)

const SAPLING_SCALE := 0.35
const UNMIRRORED: Array[String] = ["enclosure", "path"]


## The first day does not start on empty grass.
func lay_starter_park() -> void:
	var park := GameState.park
	if GameState.progress["tutorial_done"] or not park.objects.is_empty():
		return
	var corner := park.unlocked_rect().position
	for piece: Dictionary in Config.economy["starter_park"]:
		var size := _size_of(Config.item(piece["item"]))
		var uid := GameState.new_uid(ParkModel.STARTER_PREFIX)
		park.place(uid, piece["item"], size, corner + Vector2i(int(piece["at"][0]), int(piece["at"][1])))
		park.set_flipped(uid, piece.get("flipped", false))
	GameState.mark_dirty()


func buy_and_place(item_id: String, cell: Vector2i, flipped: bool = false) -> Dictionary:
	var item := Config.item(item_id)
	var locked := _lock_reason(item)
	if locked != "":
		return _fail(locked)
	var size := _size_of(item)
	if not GameState.park.can_place(size, cell, item_id):
		return _fail("invalid_cell")
	if not GameState.ledger.can_afford(item["cost"]):
		return _fail("insufficient_funds")
	var uid := GameState.new_uid("o")
	GameState.park.place(uid, item_id, size, cell)
	GameState.park.set_flipped(uid, flipped)
	_count_placement()
	Economy.spend("buy:" + uid, item["cost"], "buy:" + item_id)
	if _grows(item):
		GameState.park.set_start_xp(uid, Economy.balance("xp"))
	object_placed.emit(uid)
	_make_room_for(uid)
	return {"ok": true, "error": "", "uid": uid}


func _lock_reason(item: Dictionary) -> String:
	if item.is_empty():
		return "invalid_item"
	if Economy.level() < int(item["unlock_level"]):
		return "locked_level"
	var entitlement := Config.required_entitlement(item)
	if not entitlement.is_empty() and not Platform.store.has_entitlement(entitlement):
		return "premium_required" if item["premium"] else "pack_required"
	if Config.gift_number(item) > Economy.rewards()["reached"]:
		return "gift_locked"
	if item.has("season") and not Seasons.is_open(Config.seasons[item["season"]], GameState.today()):
		return "out_of_season"
	return _find_block(item) if item.get("found", false) else ""


func _find_block(item: Dictionary) -> String:
	if not Economy.has_found(item["id"]):
		return "not_found"
	var is_placed := GameState.park.objects.values().any(func(entry: Dictionary) -> bool: return entry["item_id"] == item["id"])
	return "already_placed" if is_placed else ""


## Why an item cannot be built even with enough level, or "".
func block_reason(item: Dictionary) -> String:
	var reason := _lock_reason(item)
	return "" if reason == "locked_level" else reason


func move_object(uid: String, cell: Vector2i, flipped: bool = false) -> bool:
	if not GameState.park.move(uid, cell):
		return false
	GameState.park.set_flipped(uid, flipped)
	GameState.mark_dirty()
	object_moved.emit(uid)
	_make_room_for(uid)
	return true


## The pieces of an enclosure step aside when something is planted on their spot.
func _make_room_for(uid: String) -> void:
	if _is_enclosure(uid):
		return
	var park := GameState.park
	var yards: Dictionary = {}
	for cell in park.cells_of(uid):
		yards[park.yard_at(cell)] = true
	yards.erase("")
	for yard: String in yards:
		var refitted: Dictionary = park.objects[yard].duplicate(true)
		EnclosureParts.refit(_item_of(yard), park.objects[yard], refitted, park.guest_cells(park.cells_of(yard)))
		if refitted.get("parts", {}) != park.objects[yard].get("parts", {}):
			park.set_shape(yard, refitted)
			object_resized.emit(yard)


func can_mirror(item_id: String) -> bool:
	var item := Config.item(item_id)
	return item["category"] not in UNMIRRORED and not item.has("joins")


func can_move_part(uid: String, part: String, cell: Vector2i) -> bool:
	var entry: Dictionary = GameState.park.objects[uid]
	return GameState.park.object_at(cell) == uid and EnclosureParts.can_move(_item_of(uid), entry, part, cell - entry["cell"])


func move_part(uid: String, part: String, cell: Vector2i) -> bool:
	if not _is_enclosure(uid) or not can_move_part(uid, part, cell):
		return false
	GameState.park.move_part(uid, part, cell)
	GameState.mark_dirty()
	object_resized.emit(uid)
	return true


func remove_object(uid: String) -> Dictionary:
	if not GameState.park.objects.has(uid):
		return _fail("invalid_uid")
	if not GameState.park.animals_in(uid).is_empty():
		return _fail("enclosure_not_empty")
	var refund := refund_for(uid)
	GameState.park.remove(uid)
	object_removed.emit(uid)
	Economy.grant("refund:" + uid, {"coins": refund}, "refund")
	GameState.mark_dirty()
	return {"ok": true, "error": "", "refund": refund}


func refund_for(uid: String) -> int:
	if ParkModel.is_starter(uid):
		return 0
	var item := _item_of(uid)
	var cost: Dictionary = item["cost"].duplicate()
	for step: Dictionary in item.get("upgrades", []).slice(0, GameState.park.level_of(uid) - 1):
		cost["coins"] += step["coins"]
	if _is_enclosure(uid):
		cost = EnclosureSizing.shape_cost(item, GameState.park.cells_of(uid).size(), _growth_tuning())
	return floori(int(cost.get("coins", 0)) * float(Config.economy["refund_ratio"]))


## What the next level of a building costs, or nothing when it has no more.
func upgrade_cost(uid: String) -> Dictionary:
	var steps: Array = _item_of(uid).get("upgrades", [])
	var level := GameState.park.level_of(uid)
	return steps[level - 1] if level <= steps.size() else {}


func upgrade(uid: String) -> Dictionary:
	var cost := upgrade_cost(uid)
	if cost.is_empty():
		return _fail("already_owned")
	if not GameState.ledger.can_afford(cost):
		return _fail("insufficient_funds")
	var level := GameState.park.level_of(uid) + 1
	GameState.park.set_level(uid, level)
	Economy.spend("upgrade:%s:%d" % [uid, level], cost, "upgrade")
	GameState.mark_dirty()
	object_upgraded.emit(uid)
	return {"ok": true, "error": ""}


## The tree that grows with every hour of focus. Empty for the rest.
func hours_growth(uid: String) -> Dictionary:
	var target := float(_item_of(uid).get("full_grown_hours", 0.0)) if GameState.park.objects.has(uid) else 0.0
	if target == 0.0:
		return {}
	var hours := float(Economy.totals()["focus_minutes_total"]) / 60.0
	return {"hours": hours, "target": target, "scale": lerpf(SAPLING_SCALE, 1.0, minf(hours / target, 1.0))}


func growth_of(uid: String) -> Dictionary:
	var start_xp := GameState.park.start_xp(uid)
	if start_xp == ParkModel.ALREADY_GROWN:
		return {}
	var kind := "animal" if GameState.park.animals.has(uid) else "plant"
	var tuning: Dictionary = Config.economy["growth"][kind]
	var gained := Economy.balance("xp") - start_xp
	return {"kind": kind, "stage": Growth.stage(tuning, gained), "scale": Growth.scale(tuning, gained), "xp_left": Growth.xp_to_next(tuning, gained)}


func grown_with(xp: int) -> Dictionary:
	var counts := {"plant": 0, "animal": 0}
	for uid: String in GameState.park.objects.keys() + GameState.park.animals.keys():
		var growth := growth_of(uid)
		if growth.is_empty():
			continue
		var kind: String = growth["kind"]
		var gained_before := Economy.balance("xp") - GameState.park.start_xp(uid) - xp
		if growth["stage"] > Growth.stage(Config.economy["growth"][kind], gained_before):
			counts[kind] += 1
	return counts


func growth_scale(uid: String) -> float:
	var by_hours := hours_growth(uid)
	return by_hours["scale"] if not by_hours.is_empty() else growth_of(uid).get("scale", 1.0)


func starting_scale(item_id: String) -> float:
	return Growth.scale(Config.economy["growth"]["plant"], 0) if _grows(Config.item(item_id)) else 1.0


func capacity_of(uid: String) -> int:
	return EnclosureSizing.capacity(_item_of(uid), GameState.park.cells_of(uid).size())


## Error key for an outline, or "" when it can be built. A new enclosure has an empty uid.
func shape_error(item_id: String, uid: String, cells: Array[Vector2i]) -> String:
	var item := Config.item(item_id)
	if cells.size() < int(_growth_tuning()["min_cells"]):
		return "too_small"
	if cells.size() > int(_growth_tuning()["max_cells"]):
		return "too_big"
	if not GameState.park.can_cover(cells, item_id, uid):
		return "no_room"
	if not EnclosureShape.is_connected_shape(cells):
		return "cannot_shrink"
	if uid != "" and EnclosureSizing.capacity(item, cells.size()) < GameState.park.animals_in(uid).size():
		return "animals_need_room"
	return "" if GameState.ledger.can_afford(shape_cost(item_id, uid, cells.size())) else "insufficient_funds"


func cell_cost(item_id: String) -> Dictionary:
	return EnclosureSizing.cell_cost(Config.item(item_id), _growth_tuning())


func shape_cost(item_id: String, uid: String, cell_count: int) -> Dictionary:
	var item := Config.item(item_id)
	if uid == "":
		return EnclosureSizing.shape_cost(item, cell_count, _growth_tuning())
	var cost := cell_cost(item_id)
	for resource: String in cost:
		cost[resource] *= maxi(0, cell_count - GameState.park.cells_of(uid).size())
	return cost


func shape_refund(uid: String, cell_count: int) -> int:
	var removed := maxi(0, GameState.park.cells_of(uid).size() - cell_count)
	var coins := int(cell_cost(GameState.park.objects[uid]["item_id"]).get("coins", 0))
	return floori(coins * removed * float(Config.economy["refund_ratio"]))


func buy_shape(item_id: String, cells: Array[Vector2i]) -> Dictionary:
	var item := Config.item(item_id)
	var error := _lock_reason(item)
	if error == "":
		error = shape_error(item_id, "", cells) if item["category"] == "enclosure" else "invalid_item"
	if error != "":
		return _fail(error)
	var cost := shape_cost(item_id, "", cells.size())
	var uid := GameState.new_uid("o")
	GameState.park.set_shape(uid, EnclosureShape.entry_for(item, blank_entry(uid, item_id, cells[0]), cells, GameState.park.guest_cells(cells)))
	_count_placement()
	Economy.spend("buy:" + uid, cost, "buy:" + item_id)
	object_placed.emit(uid)
	return {"ok": true, "error": "", "uid": uid}


func blank_entry(uid: String, item_id: String, cell: Vector2i) -> Dictionary:
	return {"uid": uid, "item_id": item_id, "cell": cell, "size": _size_of(Config.item(item_id)), "extra": []}


func reshape(uid: String, cells: Array[Vector2i]) -> Dictionary:
	if not _is_enclosure(uid):
		return _fail("invalid_uid")
	var entry: Dictionary = GameState.park.objects[uid]
	var item_id: String = entry["item_id"]
	var error := shape_error(item_id, uid, cells)
	if error != "":
		return _fail(error)
	var cost := shape_cost(item_id, uid, cells.size())
	var refund := shape_refund(uid, cells.size())
	GameState.park.set_shape(uid, EnclosureShape.entry_for(_item_of(uid), entry, cells, GameState.park.guest_cells(cells)))
	var operation := "%s:%d" % [uid, GameState.ledger.applied_count()]
	if refund > 0:
		Economy.grant("unshape:" + operation, {"coins": refund}, "refund")
	else:
		Economy.spend("shape:" + operation, cost, "grow:" + item_id)
	GameState.mark_dirty()
	object_resized.emit(uid)
	return {"ok": true, "error": "", "uid": uid}


func _is_enclosure(uid: String) -> bool:
	return GameState.park.objects.has(uid) and _item_of(uid)["category"] == "enclosure"


func _item_of(uid: String) -> Dictionary:
	return Config.item(GameState.park.objects[uid]["item_id"])


func adopt(species_id: String, enclosure_uid: String) -> Dictionary:
	var species: Dictionary = Config.species.get(species_id, {})
	if species.is_empty():
		return _fail("invalid_species")
	if Economy.level() < int(species["unlock_level"]):
		return _fail("locked_level")
	if not _is_matching_enclosure(species, enclosure_uid):
		return _fail("no_enclosure")
	if _free_capacity(enclosure_uid) <= 0:
		return _fail("enclosure_full")
	if not GameState.ledger.can_afford(species["cost"]):
		return _fail("insufficient_funds")
	var uid := GameState.new_uid("a")
	GameState.park.add_animal(uid, species_id, enclosure_uid)
	Economy.spend("adopt:" + uid, species["cost"], "adopt:" + species_id)
	GameState.park.set_start_xp(uid, Economy.balance("xp"))
	animal_adopted.emit(uid)
	return {"ok": true, "error": "", "uid": uid}


func rename_animal(uid: String, new_name: String) -> Dictionary:
	if not Platform.store.has_entitlement("premium"):
		return _fail("premium_required")
	if not GameState.park.rename_animal(uid, new_name):
		return _fail("invalid_uid")
	GameState.mark_dirty()
	animal_renamed.emit(uid)
	return {"ok": true, "error": ""}


func buy_expansion(id: String) -> Dictionary:
	for expansion: Dictionary in Config.expansions:
		if expansion["id"] != id:
			continue
		if int(expansion["size"]) <= GameState.park.unlocked_size:
			return _fail("already_owned")
		if Economy.level() < int(expansion["unlock_level"]):
			return _fail("locked_level")
		if not GameState.ledger.can_afford(expansion["cost"]):
			return _fail("insufficient_funds")
		GameState.park.unlocked_size = int(expansion["size"])
		Economy.spend("expand:" + id, expansion["cost"], "expand:" + id)
		park_expanded.emit(GameState.park.unlocked_size)
		return {"ok": true, "error": ""}
	return _fail("invalid_expansion")


func next_animal() -> Dictionary:
	var species: Array = Config.species.values()
	var owned: Array = GameState.park.animals.values().map(func(animal: Dictionary) -> String: return animal["species_id"])
	var homes: Array = Config.species.keys().filter(func(id: String) -> bool: return not enclosures_for(id).is_empty())
	return NextAnimal.pick(species, owned, Economy.level(), homes)


## The next animal, or the enclosure it needs first.
func next_prize() -> Dictionary:
	var species := next_animal()
	if species.is_empty():
		return {}
	if not enclosures_for(species["id"]).is_empty():
		return {"kind": "species", "id": species["id"], "cost": species["cost"]}
	var home := home_item(species["biome"])
	return {"kind": "item", "id": home["id"], "cost": home["cost"]}


func home_item(biome: String) -> Dictionary:
	for item: Dictionary in Config.items_in("enclosure"):
		if item["biome"] == biome:
			return item
	return {}


func enclosures_for(species_id: String) -> Array:
	var species: Dictionary = Config.species.get(species_id, {})
	var result: Array = []
	if species.is_empty():
		return result
	for uid: String in GameState.park.objects:
		if _is_matching_enclosure(species, uid) and _free_capacity(uid) > 0:
			result.append(uid)
	return result


func _is_matching_enclosure(species: Dictionary, uid: String) -> bool:
	if not GameState.park.objects.has(uid):
		return false
	var item := Config.item(GameState.park.objects[uid]["item_id"])
	return item["category"] == "enclosure" and item["biome"] == species["biome"]


func _free_capacity(enclosure_uid: String) -> int:
	return capacity_of(enclosure_uid) - GameState.park.animals_in(enclosure_uid).size()


func _count_placement() -> void:
	var placed: Dictionary = GameState.progress["objects_placed_by_day"]
	var day := GameState.today()
	placed[day] = int(placed.get(day, 0)) + 1


func _grows(item: Dictionary) -> bool:
	return item["category"] == "plant" and item.get("grows", true)


func _growth_tuning() -> Dictionary:
	return Config.economy["enclosure_growth"]


func _size_of(item: Dictionary) -> Vector2i:
	return Vector2i(int(item["size"][0]), int(item["size"][1]))


func _fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}
