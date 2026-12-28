class_name MeditationScreen
extends ScreenBase

var _minutes: Dictionary = {}
var _running: bool = false
var _run: MeditationRun


func start_saved() -> void:
	var id: String = GameState.settings["meditation_id"]
	_minutes[id] = int(GameState.settings["meditation_minutes"])
	_start(id)


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.meditate"))
	if _running:
		return
	var column := _add_scroll_body()
	column.add_child(UIKit.label(UIKit.t("med.disclaimer"), "MutedLabel", true))
	column.add_child(AmbientPicker.new(GameState.settings.get("meditation_ambient_id", "none"), _set_ambient))
	for id: String in Config.meditations:
		_add_exercise_card(column, Config.meditations[id])


func _set_ambient(id: String) -> void:
	GameState.set_setting("meditation_ambient_id", id)


func _add_exercise_card(parent: Node, exercise: Dictionary) -> void:
	var id: String = exercise["id"]
	var durations: Array = exercise["durations"]
	if not _minutes.has(id):
		_minutes[id] = int(durations[0])
	var card := UIKit.card(parent)
	card.add_child(UIKit.section_title(UIKit.t("med.%s.name" % id)))
	card.add_child(UIKit.label(UIKit.t("med.%s.desc" % id), "MutedLabel", true))
	if exercise.has("warning"):
		card.add_child(UIKit.label(UIKit.t(exercise["warning"]), "", true))
	var options: Array = []
	for minutes: int in durations:
		options.append({"id": minutes, "text": UIKit.fmt("ui.minutes", [minutes])})
	card.add_child(UIKit.chips(options, _minutes[id], _set_minutes.bind(id)))
	card.add_child(UIKit.primary_button(UIKit.t("med.start"), _start.bind(id)))


func _set_minutes(minutes: int, id: String) -> void:
	_minutes[id] = minutes


func _start(id: String) -> void:
	var result: Dictionary = MeditationService.start(id, _minutes[id])
	if not result.get("ok", true):
		UIKit.toast_error(self, result.get("error", "session_active"))
		return
	GameState.set_setting("meditation_id", id)
	GameState.set_setting("meditation_minutes", _minutes[id])
	_running = true
	_rebuild()
	_run = MeditationRun.new(id, _minutes[id])
	_run.finished.connect(_request_close)
	_root.add_child(_run)


func _request_close() -> void:
	if is_instance_valid(_run) and not _run.is_done:
		_run.confirm_end()
	else:
		super()
