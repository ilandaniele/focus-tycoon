class_name MeditationScreen
extends ScreenBase

const TONE := "Night"

var _id: String
var _preview: BreathPreview
var _options: Dictionary = {}
var _running: bool = false
var _run: MeditationRun


func backdrop() -> Backdrop:
	return Backdrop.NONE


func _ready() -> void:
	_id = GameState.settings["meditation_id"]
	super()
	_bg.add_child(NightSky.new())


func start_saved() -> void:
	_start()


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.meditate"), TONE)
	if _running:
		return
	_preview = BreathPreview.new()
	var column := _add_scroll_body()
	column.add_child(_preview)
	for id: String in Config.meditations:
		_add_option(column, id)
	column.add_child(AmbientPicker.new(GameState.settings.get("meditation_ambient_id", "none"), _set_ambient, TONE))
	column.add_child(UIKit.label(UIKit.t("med.disclaimer"), TONE + "Label", true))
	_root.add_child(UIKit.button(UIKit.t("home.start_meditation"), _start, TONE + "Start"))
	_select(_id)


func _add_option(column: VBoxContainer, id: String) -> void:
	var exercise: Dictionary = Config.meditations[id]
	var is_saved: bool = id == GameState.settings["meditation_id"]
	var option := ExerciseOption.new(exercise, int(GameState.settings["meditation_minutes"] if is_saved else exercise["durations"][0]))
	option.chosen.connect(_select.bind(id))
	option.minutes_changed.connect(_save_choice.unbind(1))
	column.add_child(option)
	_options[id] = option


func _select(id: String) -> void:
	(_options[_id] as ExerciseOption).set_open(false)
	_id = id
	(_options[_id] as ExerciseOption).set_open(true)
	_preview.show_exercise(Config.meditations[_id])
	_save_choice()


func _save_choice() -> void:
	GameState.set_setting("meditation_id", _id)
	GameState.set_setting("meditation_minutes", (_options[_id] as ExerciseOption).minutes)


func _set_ambient(id: String) -> void:
	GameState.set_setting("meditation_ambient_id", id)


func _start() -> void:
	var minutes := int(GameState.settings["meditation_minutes"])
	var result: Dictionary = MeditationService.start(_id, minutes)
	if not result.get("ok", true):
		UIKit.toast_error(self, result.get("error", "session_active"))
		return
	_running = true
	_rebuild()
	_run = MeditationRun.new(_id, minutes)
	_run.finished.connect(_request_close)
	_root.add_child(_run)


func _request_close() -> void:
	if is_instance_valid(_run) and not _run.is_done:
		_run.confirm_end()
	else:
		super()
