class_name DailyGiftDialog
extends RefCounted

const COLUMNS := 3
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
	var days: Array[Control] = []
	for index in gifts.size():
		days.append(_day(gifts[index], index, today))
		(grid if index < gifts.size() - 1 else dialog.body).add_child(days[index])
	dialog.body.add_child(_note())
	var go_on := dialog.add_button(UIKit.t("ui.continue"), true)
	go_on.hide()
	var take := UIKit.primary_button(UIKit.t("daily.take"), _claim.bind(dialog, wallet, days[today], go_on))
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
	var amounts := UIKit.hbox(20)
	amounts.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(amounts)
	for resource: String in gift:
		var row := UIKit.hbox(4)
		row.add_child(UIKit.icon_rect(resource, ICON_SIDE))
		row.add_child(UIKit.label(str(int(gift[resource])), "HeaderLabel"))
		amounts.add_child(row)
	return cell


static func _note() -> Label:
	var note := _centered(UIKit.t("daily.note"), "MutedLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return note


static func _centered(text: String, variation: String) -> Label:
	var line := UIKit.label(text, variation)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
