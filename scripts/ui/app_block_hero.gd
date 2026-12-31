class_name AppBlockHero
extends PanelContainer

const ANIMAL_SIDE := 132.0
const COPY := {
	AppBlockStatus.Step.PICK: ["app_block.pick_title", "app_block.pick_body"],
	AppBlockStatus.Step.PERMISSION: ["app_block.permission_title", "app_block.permission_body"],
	AppBlockStatus.Step.CHOOSE: ["app_block.choose_title", "app_block.choose_body"],
}

var _column: VBoxContainer


func _ready() -> void:
	theme_type_variation = AppBlockStatus.TONE + "Panel"
	_column = UIKit.vbox(14)
	add_child(_column)
	refresh()


func refresh() -> void:
	UIKit.clear(_column)
	var row := UIKit.hbox(12)
	_column.add_child(row)
	var text := UIKit.vbox(6)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	row.add_child(UIKit.picture(ArtRegistry.species_thumbnail(AppBlockStatus.ANIMAL), ANIMAL_SIDE))
	var step := AppBlockStatus.step()
	text.add_child(UIKit.label(_title(step), AppBlockStatus.TONE + "Heading", true))
	var body := _body(step)
	if body != "":
		text.add_child(UIKit.label(body, AppBlockStatus.TONE + "Label", true))
	var bar := AppBlockStatus.usage_bar()
	_column.add_child(bar)
	AppBlockStatus.fill_bar(bar)
	_add_actions(step)


func _title(step: AppBlockStatus.Step) -> String:
	if step == AppBlockStatus.Step.UNAVAILABLE:
		return UIKit.t("app_block.section")
	return UIKit.t(COPY[step][0]) if COPY.has(step) else AppBlockStatus.summary()


func _body(step: AppBlockStatus.Step) -> String:
	if step == AppBlockStatus.Step.UNAVAILABLE:
		return AppBlockStatus.unsupported_text(AppBlockStatus.is_phone(), Platform.session_guard.is_supported())
	if COPY.has(step):
		return UIKit.t(COPY[step][1])
	return UIKit.t("app_block.limit_help") if AppBlockStatus.limit_min() > 0 else ""


func _add_actions(step: AppBlockStatus.Step) -> void:
	match step:
		AppBlockStatus.Step.UNAVAILABLE:
			return
		AppBlockStatus.Step.PICK:
			_column.add_child(UIKit.button(UIKit.t("app_block.pick_first"), _pick_apps, AppBlockStatus.TONE + "Start"))
			return
		AppBlockStatus.Step.PERMISSION:
			_column.add_child(UIKit.button(UIKit.t("app_block.grant"), ask_permission.bind(self), AppBlockStatus.TONE + "Start"))
	var links := HFlowContainer.new()
	for direction in ["h", "v"]:
		links.add_theme_constant_override(direction + "_separation", 8)
	_column.add_child(links)
	for link: Array in [[UIKit.fmt("app_block.pick", [Platform.app_blocker.selected_count()]), _pick_apps], [UIKit.t("app_block.usage"), _show_usage]]:
		var button := UIKit.button(link[0], link[1], AppBlockStatus.TONE + "Chip")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(button)


static func ask_permission(from: Node) -> void:
	var dialog := ModalDialog.open(from, UIKit.t("app_block.disclosure_title"))
	dialog.body.add_child(UIKit.label(UIKit.t("app_block.disclosure_android"), "", true))
	dialog.add_button(UIKit.t("app_block.disclosure_accept"), true, Platform.app_blocker.request_permissions)
	dialog.add_button(UIKit.t("app_block.disclosure_cancel"), false)


func _pick_apps() -> void:
	Platform.app_blocker.pick_apps(AppBlockTexts.picker())


func _show_usage() -> void:
	Platform.app_blocker.show_usage_report(AppBlockTexts.usage())
