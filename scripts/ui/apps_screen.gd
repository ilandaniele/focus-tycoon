class_name AppsScreen
extends ScreenBase

const ID := "apps"

var _hero: AppBlockHero
var _options: AppBlockOptions


func _ready() -> void:
	super()
	Platform.app_blocker.selection_changed.connect(_refresh.unbind(1))
	Platform.app_blocker.permissions_changed.connect(_refresh)


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("app_block.tile"))
	var column := _add_scroll_body()
	_hero = AppBlockHero.new()
	column.add_child(_hero)
	_options = AppBlockOptions.new()
	_options.changed.connect(_hero.refresh)
	column.add_child(_options)
	if Platform.session_guard.is_supported():
		column.add_child(AwayCard.new())
	_show_options()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _hero != null:
		_refresh()


func _refresh() -> void:
	_hero.refresh()
	_show_options()
	FocusService.sync_app_block()


func _show_options() -> void:
	_options.visible = Platform.app_blocker.is_supported() and Platform.app_blocker.selected_count() > 0
