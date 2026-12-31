class_name SessionLauncher
extends VBoxContainer

signal start_requested(mode: String)
signal open_requested(screen_name: String)
signal adopt_requested

var _tiles: VBoxContainer
var _sessions: HBoxContainer
var _card: StartCard
var _hidden_by: Dictionary = {}
var _apps: AppsTile


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles = UIKit.vbox(12)
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tiles)
	_sessions = UIKit.hbox(12)
	_sessions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tiles.add_child(_sessions)
	for mode in SessionModes.ALL:
		_sessions.add_child(SessionTile.new(mode, choose.bind(mode)))
	_apps = AppsTile.new(open_requested.emit.bind(AppsScreen.ID))
	_tiles.add_child(_apps)
	_apps.add_close(_show_apps.bind(false))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _apps != null:
		_show_apps(true)


func _show_apps(is_shown: bool) -> void:
	_apps.visible = is_shown
	_apps.modulate.a = 1.0


func choose(mode: String) -> void:
	if mode == SessionModes.FOCUS and FocusService.is_active():
		open_requested.emit(mode)
		return
	if SessionModes.is_locked(mode):
		_explain_locked()
		return
	close_card()
	_card = StartCard.new(mode)
	_card.start_requested.connect(func() -> void: start_requested.emit(mode))
	_card.options_requested.connect(func() -> void: open_requested.emit(mode))
	_card.adopt_requested.connect(adopt_requested.emit)
	_card.closed.connect(close_card)
	add_child(_card)
	_tiles.visible = false


func _explain_locked() -> void:
	var dialog := ModalDialog.open(self, UIKit.t("home.locked_title"))
	dialog.body.add_child(UIKit.label(UIKit.t("home.locked_body"), "", true))
	dialog.add_button(UIKit.t("ui.close"), true)


func close_card() -> bool:
	if _card == null:
		return false
	_card.queue_free()
	remove_child(_card)
	_card = null
	_tiles.visible = true
	refresh()
	return true


func refresh() -> void:
	for tile: SessionTile in _sessions.get_children():
		tile.refresh()


func hide_like(other: SessionLauncher) -> void:
	_hidden_by = other._hidden_by
	visible = _hidden_by.is_empty()
	ready.connect(_show_apps.bind(other._apps.visible), CONNECT_ONE_SHOT)


func set_hidden(reason: String, is_hidden: bool) -> void:
	if is_hidden:
		_hidden_by[reason] = true
	else:
		_hidden_by.erase(reason)
	visible = _hidden_by.is_empty()
