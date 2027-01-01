class_name DailyGiftDialog
extends RefCounted

const COLUMNS := 4
const ICON_SIDE := 44.0
const PAST_ALPHA := 0.45


static func show_card(from: Node) -> ModalDialog:
	var dialog := ModalDialog.open(from, UIKit.t("daily.title"))
	var wallet := RewardWallet.new({})
	dialog.body.add_child(wallet)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	dialog.body.add_child(grid)
	var today := Economy.daily_gift_number()
	var gifts: Array = Config.rewards["daily_gift"]
	for index in gifts.size():
		grid.add_child(_day(gifts[index], index, today))
	dialog.body.add_child(_note())
	var go_on := dialog.add_button(UIKit.t("ui.continue"), true)
	go_on.hide()
	var take := UIKit.primary_button(UIKit.t("daily.take"), _claim.bind(dialog, wallet, grid.get_child(today), go_on))
	take.pressed.connect(take.hide)
	dialog.body.add_child(take)
	return dialog


static func _claim(dialog: ModalDialog, wallet: RewardWallet, cell: Control, go_on: Button) -> void:
	go_on.show()
	var result := Economy.claim_daily_gift()
	if result["ok"]:
		Juice.bump(cell)
		Juice.celebrate(dialog, "fanfare")
		wallet.receive(result["reward"], cell)


static func _day(gift: Dictionary, index: int, today: int) -> PanelContainer:
	var cell := PanelContainer.new()
	cell.theme_type_variation = "PrizeReadyPanel" if index == today else "InsetPanel"
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.modulate.a = PAST_ALPHA if index < today else 1.0
	var column := UIKit.vbox(4)
	cell.add_child(column)
	column.add_child(_centered(UIKit.fmt("daily.visit", [index + 1]), "MutedLabel"))
	for resource: String in gift:
		var row := UIKit.hbox(4)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(UIKit.icon_rect(resource, ICON_SIDE))
		row.add_child(UIKit.label(str(int(gift[resource])), "HeaderLabel"))
		column.add_child(row)
	return cell


static func _note() -> Label:
	var note := _centered(UIKit.t("daily.note"), "MutedLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return note


static func _centered(text: String, variation: String) -> Label:
	var line := UIKit.label(text, variation)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
