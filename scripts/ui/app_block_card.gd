class_name AppBlockCard
extends RefCounted

var _status: Label
var _pick_button: Button


func build(parent: Node) -> void:
	var card := UIKit.card(parent)
	card.add_child(UIKit.section_title(UIKit.t("app_block.section")))
	card.add_child(UIKit.label(UIKit.t("app_block.section_body"), "MutedLabel", true))
	card.add_child(UIKit.switch_row(UIKit.t("app_block.enabled"), GameState.settings.get("app_block", false), _set_enabled.bind(card)))
	_status = UIKit.label("", "", true)
	card.add_child(_status)
	card.add_child(UIKit.button(UIKit.t("app_block.grant"), _confirm_permissions.bind(card)))
	_pick_button = UIKit.button("", func() -> void: Platform.app_blocker.pick_apps(AppBlockTexts.picker()))
	card.add_child(_pick_button)
	card.add_child(UIKit.button(UIKit.t("app_block.usage"), func() -> void: Platform.app_blocker.show_usage_report(AppBlockTexts.usage())))
	Platform.app_blocker.selection_changed.connect(_on_selection_changed)
	Platform.app_blocker.permissions_changed.connect(refresh)
	card.tree_exiting.connect(_disconnect)
	refresh()


func refresh() -> void:
	var granted := Platform.app_blocker.has_permissions()
	_status.text = UIKit.t("app_block.permission_ok" if granted else "app_block.permission_missing")
	_pick_button.text = UIKit.fmt("app_block.pick", [Platform.app_blocker.selected_count()])
	FocusService.sync_app_block()


func _set_enabled(enabled: bool, card: Node) -> void:
	GameState.set_setting("app_block", enabled)
	if enabled and not Platform.app_blocker.has_permissions():
		_confirm_permissions(card)
	refresh()


func _confirm_permissions(card: Node) -> void:
	var dialog := ModalDialog.open(card, UIKit.t("app_block.disclosure_title"))
	var body_key := "app_block.disclosure_ios" if OS.get_name() == "iOS" else "app_block.disclosure_android"
	dialog.body.add_child(UIKit.label(UIKit.t(body_key), "", true))
	dialog.add_button(UIKit.t("app_block.disclosure_accept"), true, Platform.app_blocker.request_permissions)
	dialog.add_button(UIKit.t("app_block.disclosure_cancel"), false)


func _on_selection_changed(_count: int) -> void:
	refresh()


func _disconnect() -> void:
	Platform.app_blocker.selection_changed.disconnect(_on_selection_changed)
	Platform.app_blocker.permissions_changed.disconnect(refresh)
