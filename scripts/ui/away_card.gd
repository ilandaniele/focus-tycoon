class_name AwayCard
extends VBoxContainer

var _grant: Button


func _ready() -> void:
	var card := UIKit.card(self)
	card.add_child(UIKit.switch_row(UIKit.t("away.setting"), GameState.settings["away_pause"], _set_enabled))
	card.add_child(UIKit.label(UIKit.t("away.setting_help"), "MutedLabel", true))
	_grant = UIKit.primary_button(UIKit.t("app_block.grant"), AwayPause.explain.bind(self))
	card.add_child(_grant)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _grant != null:
		_refresh()


func _refresh() -> void:
	_grant.visible = GameState.settings["away_pause"] and not Platform.session_guard.has_permission()


func _set_enabled(enabled: bool) -> void:
	GameState.set_setting("away_pause", enabled)
	FocusService.watch_session()
	_refresh()
