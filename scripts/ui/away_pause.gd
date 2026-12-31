class_name AwayPause
extends RefCounted


static func offer_once(from: Node) -> void:
	if not GameState.progress["tutorial_done"]:
		return
	var guard := Platform.session_guard
	if GameState.settings["away_asked"] or not GameState.settings["away_pause"] or not guard.is_supported() or guard.has_permission():
		return
	GameState.set_setting("away_asked", true)
	explain(from)


static func explain(from: Node) -> void:
	var dialog := ModalDialog.open(from, UIKit.t("away.ask_title"))
	var body := "away.ask_android" if OS.get_name() == "Android" else "away.ask_web"
	dialog.body.add_child(UIKit.label(UIKit.t(body), "", true))
	dialog.add_button(UIKit.t("app_block.disclosure_accept"), true, Platform.session_guard.request_permission)
	dialog.add_button(UIKit.t("app_block.disclosure_cancel"), false)
