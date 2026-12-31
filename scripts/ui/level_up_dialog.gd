class_name LevelUpDialog
extends RefCounted

const COLUMNS := 3
const PICTURE_SIZE := 120.0
const MAX_PICTURES := 6


static func show_card(from: Node, level: int, unlocked: Array, on_place: Callable) -> ModalDialog:
	var dialog := ModalDialog.open(from, UIKit.fmt("levelup.title", [level]))
	if not unlocked.is_empty():
		dialog.body.add_child(UIKit.label(UIKit.t("levelup.unlocked"), "HeaderLabel"))
		dialog.body.add_child(_unlocked_grid(unlocked.slice(0, MAX_PICTURES)))
	if unlocked.size() > MAX_PICTURES:
		dialog.body.add_child(UIKit.label(UIKit.fmt("levelup.more", [unlocked.size() - MAX_PICTURES]), "MutedLabel"))
	if not unlocked.is_empty():
		dialog.add_button(UIKit.t("levelup.place"), true, on_place.bind(unlocked[0]))
	dialog.add_button(UIKit.t("ui.continue"), unlocked.is_empty())
	Juice.celebrate(dialog, "fanfare")
	return dialog


static func _unlocked_grid(unlocked: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for index in unlocked.size():
		var cell := _cell(unlocked[index])
		grid.add_child(cell)
		cell.ready.connect(Juice.enter.bind(cell, index))
	return grid


static func _cell(id: String) -> VBoxContainer:
	var is_species := Config.species.has(id)
	var cell := UIKit.vbox(2)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(UIKit.picture(ArtRegistry.species_thumbnail(id) if is_species else ArtRegistry.item_thumbnail(id), PICTURE_SIZE))
	var caption := UIKit.label(UIKit.t(("species." if is_species else "item.") + id), "MutedLabel", true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(caption)
	return cell
