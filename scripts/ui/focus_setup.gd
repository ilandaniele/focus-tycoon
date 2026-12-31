class_name FocusSetup
extends VBoxContainer

signal start_requested(plan: Dictionary)
signal apps_requested

var _minutes: int = GameState.settings["default_minutes"]
var _mode: String = GameState.settings["default_mode"]
var _ambient: String = GameState.settings["ambient_id"]
var _hero: DurationHero
var _rounds: RoundsCard


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 16)
	var scroll := UIKit.scroll_body(self)
	var column := UIKit.vbox(16)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	_hero = DurationHero.new(_minutes)
	column.add_child(_hero)
	_add_modes(UIKit.card(column))
	_rounds = RoundsCard.new(GameState.settings["cycles"], GameState.settings["break_min"], _minutes)
	column.add_child(_rounds)
	_hero.minutes_changed.connect(_set_minutes)
	_rounds.preset_chosen.connect(_hero.set_minutes)
	_rounds.changed.connect(_show_reward)
	_show_reward()
	column.add_child(AmbientPicker.new(_ambient, _set_ambient))
	if Platform.app_blocker.is_supported():
		column.add_child(AppsTile.new(apps_requested.emit))
	add_child(UIKit.button(UIKit.t("home.start_focus"), _on_start, DurationHero.TONE + "Start"))


static func saved_plan() -> Dictionary:
	var settings: Dictionary = GameState.settings
	var cycles: int = settings["cycles"]
	return {"minutes": settings["default_minutes"], "mode": settings["default_mode"], "cycles": cycles, "break_min": settings["break_min"] if cycles > 1 else 0}


func _add_modes(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("focus.mode")))
	var options: Array = []
	for mode: String in Config.economy["modes"]:
		options.append({"id": mode, "text": UIKit.t("mode." + mode)})
	card.add_child(UIKit.chips(options, _mode, _set_mode))


func _set_minutes(minutes: int) -> void:
	_minutes = minutes
	_rounds.set_minutes(minutes)
	_show_reward()


func _show_reward() -> void:
	_hero.show_reward(_minutes * _rounds.cycles)


func _set_mode(mode: String) -> void:
	_mode = mode


func _set_ambient(id: String) -> void:
	_ambient = id


func _on_start() -> void:
	GameState.set_setting("default_minutes", _minutes)
	GameState.set_setting("default_mode", _mode)
	GameState.set_setting("cycles", _rounds.cycles)
	GameState.set_setting("break_min", _rounds.break_min)
	GameState.set_setting("ambient_id", _ambient)
	start_requested.emit(saved_plan())
