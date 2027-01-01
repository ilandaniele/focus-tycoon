extends Node

signal resources_changed(balances: Dictionary)
signal level_up(level: int, unlocked: Array)
signal objectives_changed
signal achievement_earned(id: String)
signal animal_gilded(uid: String)

const GIFT_PREFIX := "gift:"
const SURPRISE_PREFIX := "surprise:"
const VISIT_PREFIX := "visit:"
const FIND_PREFIX := "find:"
const GOLDEN_PREFIX := "golden:"
const TIP_PREFIX := "tip:%s:"

var _checking_achievements := false


func grant(key: String, delta: Dictionary, reason: String) -> Dictionary:
	return _apply(key, delta, reason)


func spend(key: String, cost: Dictionary, reason: String) -> Dictionary:
	var delta: Dictionary = {}
	for resource: String in cost:
		delta[resource] = -int(cost[resource])
	var result := _apply(key, delta, reason)
	refill_tester()
	return result


func refill_tester() -> void:
	if not Platform.store.is_tester():
		return
	var missing: Dictionary = {}
	for resource: String in Config.economy["tester"]:
		missing[resource] = maxi(0, int(Config.economy["tester"][resource]) - balance(resource))
	if missing.values().max() > 0:
		_apply("tester:%d" % GameState.ledger.applied_count(), missing, "tester")


func balance(resource: String) -> int:
	return GameState.ledger.get_balance(resource)


func level() -> int:
	return Progression.level_for_xp(Config.economy, balance("xp"))


func day_metrics(day: String) -> Dictionary:
	var tz: int = GameState.clock.tz_offset_seconds()
	var min_reward: float = float(Config.economy["focus"]["min_reward_minutes"])
	var min_seconds: int = int(Config.economy["meditation"]["min_seconds"])
	return {
		"sessions_completed": Stats.completed_count(GameState.focus_sessions, day, tz),
		"focus_minutes": Stats.rewarded_focus_minutes(GameState.focus_sessions, day, tz, min_reward),
		"meditation_minutes": Stats.meditation_minutes(GameState.meditation_sessions, day, tz, min_seconds),
		"objects_placed": int(GameState.progress["objects_placed_by_day"].get(day, 0)),
	}


func objectives_today() -> Array:
	var day := GameState.today()
	var metrics := day_metrics(day)
	var pool: Array = Config.objectives["daily_pool"]
	var result: Array = []
	for id in DailyObjectives.pick(pool, day, int(Config.objectives["daily_count"])):
		var def: Dictionary = _find(pool, id)
		var entry: Dictionary = def.duplicate()
		entry.merge(DailyObjectives.progress(def, metrics))
		entry["claimed"] = GameState.ledger.has_key(_daily_key(day, id))
		result.append(entry)
	return result


func claim_objective(id: String) -> Dictionary:
	for entry: Dictionary in objectives_today():
		if entry["id"] != id:
			continue
		if entry["claimed"]:
			return {"ok": false, "error": "already_claimed"}
		if not entry["done"]:
			return {"ok": false, "error": "not_done"}
		var result := grant(_daily_key(GameState.today(), id), entry["reward"], "objective")
		objectives_changed.emit()
		return {"ok": result["ok"], "error": result["error"], "reward": entry["reward"]}
	return {"ok": false, "error": "not_done"}


func mission_chains() -> Array:
	var metrics := totals()
	var result: Array = []
	for chain: Dictionary in Config.objectives["mission_chains"]:
		result.append(MissionChains.current(chain, _claimed_steps(chain), metrics))
	return result


func claim_mission(chain_id: String) -> Dictionary:
	var chain := _find(Config.objectives["mission_chains"], chain_id)
	if chain.is_empty():
		return {"ok": false, "error": "unknown_mission"}
	var entry := MissionChains.current(chain, _claimed_steps(chain), totals())
	if not entry.get("done", false):
		return {"ok": false, "error": "not_done"}
	var result := grant(_mission_key(chain_id, entry["step"]), entry["reward"], "mission")
	return {"ok": result["ok"], "error": result["error"], "reward": entry["reward"]}


func check_achievements() -> void:
	if _checking_achievements:
		return
	_checking_achievements = true
	var earned: Dictionary = GameState.progress["achievements"]
	var defs: Array = Config.objectives["achievements"]
	var fresh := Achievements.evaluate(defs, totals(), earned)
	while not fresh.is_empty():
		for id in fresh:
			earned[id] = GameState.now()
			_apply("ach:" + id, _find(defs, id)["reward"], "achievement")
			achievement_earned.emit(id)
		fresh = Achievements.evaluate(defs, totals(), earned)
	_checking_achievements = false


func achievements() -> Array:
	var metrics := totals()
	return Config.objectives["achievements"].map(func(def: Dictionary) -> Dictionary:
		var entry := def.merged(DailyObjectives.progress(def, metrics))
		entry["earned"] = GameState.progress["achievements"].has(def["id"])
		return entry)


func rewards() -> Dictionary:
	var claims: Dictionary = {}
	for kind: String in Config.rewards["bonus_points"]:
		claims[kind] = GameState.ledger.count_keys(kind + ":")
	var points := RewardsTrack.points(Config.rewards, balance("xp"), claims)
	return RewardsTrack.progress(Config.rewards, points, GameState.ledger.count_keys(GIFT_PREFIX))


func claim_gifts() -> Dictionary:
	var track := rewards()
	if track["pending"] == 0:
		return {"ok": false, "error": "not_done"}
	var total: Dictionary = {}
	for number in range(track["claimed"] + 1, track["reached"] + 1):
		var reward := RewardsTrack.gift(Config.rewards, number)
		grant(GIFT_PREFIX + str(number), reward, "gift")
		for resource: String in reward:
			total[resource] = int(total.get(resource, 0)) + int(reward[resource])
	return {"ok": true, "error": "", "reward": total}


func has_surprise() -> bool:
	return _surprise_sessions_today().any(_is_unopened)


func sessions_until_better_surprise() -> int:
	return SurpriseChest.sessions_until_boost(Config.rewards["surprise"], _surprise_sessions_today().size())


func open_surprises() -> Dictionary:
	var tuning: Dictionary = Config.rewards["surprise"]
	var sessions := _surprise_sessions_today()
	var rolls: Array = []
	var finds: Array[String] = []
	for index in sessions.size():
		if _is_unopened(sessions[index]):
			var opened := SurpriseChest.roll(tuning, sessions[index], index + 1)
			grant(_surprise_key(sessions[index]), opened["reward"], "surprise")
			rolls.append(opened)
			var found := SurpriseChest.find(tuning, sessions[index], _finds_left())
			if found != "":
				_keep_find(found)
				finds.append(found)
	return SurpriseChest.merge(tuning, rolls).merged({"finds": finds})


func has_found(item_id: String) -> bool:
	return GameState.ledger.has_key(FIND_PREFIX + item_id)


func is_golden(animal_uid: String) -> bool:
	return GameState.ledger.has_key(GOLDEN_PREFIX + animal_uid)


## Ornaments not found yet and animals without a golden coat.
func _finds_left() -> Array:
	var items := Config.found_items().map(func(item: Dictionary) -> String: return item["id"])
	return items.filter(func(id: String) -> bool: return not has_found(id)) + GameState.park.animals.keys().filter(func(uid: String) -> bool: return not is_golden(uid))


func _keep_find(id: String) -> void:
	if Config.catalog.has(id):
		grant(FIND_PREFIX + id, {}, "find")
	else:
		grant(GOLDEN_PREFIX + id, {}, "find")
		animal_gilded.emit(id)


func has_daily_gift() -> bool:
	return GameState.progress["tutorial_done"] and not GameState.ledger.has_key(VISIT_PREFIX + GameState.today())


## The gift of each visit. It counts visits, not days in a row, so a day away loses nothing.
func daily_gift_number() -> int:
	return GameState.ledger.count_keys(VISIT_PREFIX) % Config.rewards["daily_gift"].size()


func claim_daily_gift() -> Dictionary:
	if not has_daily_gift():
		return {"ok": false, "error": "already_claimed"}
	var reward: Dictionary = Config.rewards["daily_gift"][daily_gift_number()]
	var result := grant(VISIT_PREFIX + GameState.today(), reward, "daily_gift")
	return {"ok": result["ok"], "error": result["error"], "reward": reward}


func tips_left() -> int:
	return int(Config.economy["tips"]["daily_most"]) - GameState.ledger.count_keys(TIP_PREFIX % GameState.today())


func collect_tip() -> int:
	if tips_left() <= 0:
		return 0
	var coins := int(Config.economy["tips"]["coins"])
	grant(TIP_PREFIX % GameState.today() + str(tips_left()), {"coins": coins}, "tip")
	return coins


func _surprise_sessions_today() -> Array:
	var tz: int = GameState.clock.tz_offset_seconds()
	var today := GameState.today()
	return GameState.focus_sessions.filter(func(session: Dictionary) -> bool:
		return DayKey.of(int(session["ended_at"]), tz) == today and SurpriseChest.is_eligible(Config.rewards["surprise"], session))


func _is_unopened(session: Dictionary) -> bool:
	return not GameState.ledger.has_key(_surprise_key(session))


func _surprise_key(session: Dictionary) -> String:
	return SURPRISE_PREFIX + str(session["id"])


func totals() -> Dictionary:
	var tz: int = GameState.clock.tz_offset_seconds()
	var min_reward: float = float(Config.economy["focus"]["min_reward_minutes"])
	var min_seconds: int = int(Config.economy["meditation"]["min_seconds"])
	var focus_minutes := 0.0
	var completed := 0
	for session: Dictionary in GameState.focus_sessions:
		if float(session["effective_min"]) >= min_reward:
			focus_minutes += float(session["effective_min"])
		if session["status"] == "completed":
			completed += 1
	var species_ids: Dictionary = {}
	for animal: Dictionary in GameState.park.animals.values():
		species_ids[animal["species_id"]] = true
	var result := {
		"sessions_completed_total": completed,
		"focus_minutes_total": focus_minutes,
		"animals_total": GameState.park.animals.size(),
		"objects_total": GameState.park.own_objects().size(),
		"species_distinct": species_ids.size(),
		"meditation_days_distinct": Stats.distinct_meditation_days(GameState.meditation_sessions, tz, min_seconds),
		"level": level(),
	}
	result.merge(Gardens.progress(Config.gardens, GameState.park))
	return result


func _apply(key: String, delta: Dictionary, reason: String) -> Dictionary:
	var old_level := level()
	var result := GameState.ledger.apply(key, delta, reason, GameState.now())
	if not result["ok"] or result["duplicate"]:
		return result
	GameState.mark_dirty()
	resources_changed.emit(GameState.ledger.balances)
	var new_level := level()
	if new_level > old_level:
		level_up.emit(new_level, Progression.newly_unlocked(Config.catalog, Config.species, old_level, new_level))
	check_achievements()
	objectives_changed.emit()
	return result


func _find(defs: Array, id: String) -> Dictionary:
	for def: Dictionary in defs:
		if def["id"] == id:
			return def
	return {}


func _daily_key(day: String, id: String) -> String:
	return "daily:%s:%s" % [day, id]


func _claimed_steps(chain: Dictionary) -> int:
	var claimed := 0
	while claimed < chain["steps"].size() and GameState.ledger.has_key(_mission_key(chain["id"], claimed)):
		claimed += 1
	return claimed


func _mission_key(chain_id: String, step: int) -> String:
	return "mission:%s:%d" % [chain_id, step]
