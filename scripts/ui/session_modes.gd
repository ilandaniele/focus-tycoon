class_name SessionModes
extends RefCounted

const FOCUS := "focus"
const MEDITATION := "meditation"
const ALL: Array[String] = [FOCUS, MEDITATION]
const STYLES := {
	FOCUS: {"title": "hud.focus", "start": "home.start_focus", "animal": "fox", "tone": "Day"},
	MEDITATION: {"title": "hud.meditate", "start": "home.start_meditation", "animal": "owl", "tone": "Night"},
}


static func is_locked(mode: String) -> bool:
	return mode == MEDITATION and FocusService.is_active()


static func saved_minutes(mode: String) -> int:
	return int(GameState.settings["default_minutes" if mode == FOCUS else "meditation_minutes"])


static func save_minutes(mode: String, minutes: int) -> void:
	GameState.set_setting("default_minutes" if mode == FOCUS else "meditation_minutes", minutes)


static func minute_options(mode: String) -> Array:
	var options: Array = (Config.economy["focus"]["presets"] if mode == FOCUS else _exercise()["durations"]).duplicate()
	var saved := saved_minutes(mode)
	if saved not in options.map(func(value: Variant) -> int: return int(value)):
		options.append(saved)
		options.sort()
	return options


static func detail(mode: String) -> String:
	if mode == MEDITATION:
		return UIKit.t("med.%s.name" % GameState.settings["meditation_id"])
	return UIKit.t("mode." + str(GameState.settings["default_mode"]))


static func rounds(mode: String) -> int:
	return int(GameState.settings["cycles"]) if mode == FOCUS else 1


static func total_minutes(mode: String) -> int:
	return saved_minutes(mode) * rounds(mode)


static func expected_reward(mode: String) -> Dictionary:
	return reward_for(mode, total_minutes(mode))


static func reward_for(mode: String, minutes: int) -> Dictionary:
	var today: Dictionary = Economy.day_metrics(GameState.today())
	if mode == FOCUS:
		return RewardCalculator.focus_reward(Config.economy, minutes, true, today["focus_minutes"])
	return RewardCalculator.meditation_reward(Config.economy, minutes * 60, today["meditation_minutes"])


static func _exercise() -> Dictionary:
	return Config.meditations[GameState.settings["meditation_id"]]
