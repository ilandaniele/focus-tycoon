class_name ObjectSheet
extends PanelContainer

signal dismissed
signal part_requested(uid: String)

var _uid: String = ""
var _part: String = EnclosureParts.WHOLE
var _world: Variant = null


static func open(parent: Control, world: Variant, uid: String, part: String = EnclosureParts.WHOLE) -> ObjectSheet:
	var sheet := ObjectSheet.new()
	sheet._uid = uid
	sheet._part = part
	sheet._world = world
	parent.add_child(sheet)
	return sheet


func _ready() -> void:
	theme_type_variation = "CardPanel"
	SideMargins.pin_to_bottom(self, 170.0)
	var entry: Dictionary = GameState.park.objects.get(_uid, {})
	var item_id: String = entry.get("item_id", "")
	var column := UIKit.vbox(10)
	add_child(column)
	if _part != EnclosureParts.WHOLE:
		_add_part(column, Config.item(item_id))
		return
	column.add_child(UIKit.label(UIKit.fmt("part.selected", [UIKit.t("item." + item_id)]), "HeaderLabel"))
	_add_growth_stage(column, _uid)
	if Config.item(item_id)["category"] == "enclosure":
		_add_enclosure(column)
	var row := UIKit.hbox(10)
	column.add_child(row)
	row.add_child(UIKit.secondary_button(UIKit.t("sheet.move"), _move))
	var remove_label := UIKit.fmt("sheet.remove", [ParkService.refund_for(_uid)])
	row.add_child(UIKit.button(remove_label, _remove))
	column.add_child(UIKit.button(UIKit.t("ui.close"), _dismiss))


func _add_part(column: VBoxContainer, item: Dictionary) -> void:
	column.add_child(UIKit.label(UIKit.fmt("part.selected", [_part_name(item)]), "HeaderLabel"))
	column.add_child(UIKit.label(UIKit.t("item." + str(item["id"])), "MutedLabel"))
	var row := UIKit.hbox(10)
	column.add_child(row)
	if _part == EnclosureParts.BORDER:
		row.add_child(UIKit.secondary_button(UIKit.t("sheet.shape"), _shape))
		row.add_child(UIKit.button(UIKit.t("part.whole"), _move))
	else:
		row.add_child(UIKit.secondary_button(UIKit.t("sheet.move"), _move_part))
		row.add_child(UIKit.button(UIKit.t("part.show_all"), part_requested.emit.bind(_uid)))
	column.add_child(UIKit.button(UIKit.t("ui.close"), _dismiss))


func _part_name(item: Dictionary) -> String:
	if EnclosureParts.kind_of(_part) in [EnclosureParts.BORDER, EnclosureParts.SIGN]:
		return UIKit.t("part." + _part)
	return UIKit.t("item." + EnclosureParts.art_key(item, _part).get_file())


func _move_part() -> void:
	_world.begin_move_part(_uid, _part)
	_dismiss()


func _add_enclosure(column: VBoxContainer) -> void:
	var residents := GameState.park.animals_in(_uid).size()
	column.add_child(UIKit.label(UIKit.fmt("sheet.enclosure_info", [GameState.park.cells_of(_uid).size(), residents, ParkService.capacity_of(_uid)])))
	column.add_child(UIKit.secondary_button(UIKit.t("sheet.shape"), _shape))
	for animal: Dictionary in GameState.park.animals_in(_uid):
		column.add_child(_animal_row(animal["uid"]))


func _animal_row(animal_uid: String) -> HBoxContainer:
	var row := UIKit.hbox(10)
	var name_label := UIKit.label(AnimalNameDialog.label_for(animal_uid))
	var info := UIKit.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(name_label)
	_add_growth_stage(info, animal_uid)
	row.add_child(info)
	var refresh := func() -> void: name_label.text = AnimalNameDialog.label_for(animal_uid)
	row.add_child(UIKit.secondary_button(UIKit.t("animal_name.open"), func() -> void: AnimalNameDialog.open(self, animal_uid, refresh)))
	return row


func _add_growth_stage(column: VBoxContainer, uid: String) -> void:
	var growth := ParkService.growth_of(uid)
	if growth.is_empty():
		return
	var stage_name := UIKit.t("growth.%s.%d" % [growth["kind"], growth["stage"]])
	var text := stage_name if growth["xp_left"] == 0 else UIKit.fmt("growth.next", [stage_name, growth["xp_left"]])
	column.add_child(UIKit.label(text, "MutedLabel"))


func _move() -> void:
	_world.begin_move(_uid)
	_dismiss()


func _shape() -> void:
	_world.begin_shape(_uid)
	_dismiss()


func _remove() -> void:
	var result: Dictionary = ParkService.remove_object(_uid)
	if not result.get("ok", false):
		UIKit.toast_error(self, result.get("error", "enclosure_not_empty"))
	_dismiss()


func _dismiss() -> void:
	if _world != null:
		_world.deselect()
	dismissed.emit()
	queue_free()
