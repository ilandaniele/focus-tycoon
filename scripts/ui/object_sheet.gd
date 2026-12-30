class_name ObjectSheet
extends PanelContainer

signal dismissed

var uid: String = ""
var part: String = EnclosureParts.WHOLE
var _world: Variant = null


static func open(parent: Control, world: Variant, object_uid: String, object_part: String = EnclosureParts.WHOLE) -> ObjectSheet:
	var sheet := ObjectSheet.new()
	sheet.uid = object_uid
	sheet.part = object_part
	sheet._world = world
	parent.add_child(sheet)
	return sheet


func _ready() -> void:
	theme_type_variation = "CardPanel"
	SideMargins.pin_to_bottom(self, 170.0)
	var entry: Dictionary = GameState.park.objects.get(uid, {})
	var item_id: String = entry.get("item_id", "")
	var column := UIKit.vbox(10)
	add_child(column)
	if part != EnclosureParts.WHOLE:
		_add_part(column, Config.item(item_id))
		return
	column.add_child(UIKit.label(UIKit.t("item." + item_id), "HeaderLabel"))
	_add_growth_stage(column, uid)
	if Config.item(item_id)["category"] == "enclosure":
		_add_enclosure(column)
	else:
		column.add_child(UIKit.label(UIKit.t("sheet.drag_hint"), "MutedLabel", true))
	var row := UIKit.hbox(10)
	column.add_child(row)
	if ParkService.can_mirror(item_id):
		row.add_child(UIKit.button(UIKit.t("build.mirror"), _mirror))
	row.add_child(UIKit.button(UIKit.fmt("sheet.remove", [ParkService.refund_for(uid)]), _remove))
	row.add_child(UIKit.button(UIKit.t("ui.close"), _dismiss))


func _add_part(column: VBoxContainer, item: Dictionary) -> void:
	column.add_child(UIKit.label(_part_name(item), "HeaderLabel"))
	column.add_child(UIKit.label(UIKit.t("sheet.drag_hint"), "MutedLabel", true))
	column.add_child(UIKit.button(UIKit.t("ui.close"), _dismiss))


func _part_name(item: Dictionary) -> String:
	if part == EnclosureParts.SIGN:
		return UIKit.t("part.sign")
	return UIKit.t("item." + EnclosureParts.art_key(item, part).get_file())


func _add_enclosure(column: VBoxContainer) -> void:
	var residents := GameState.park.animals_in(uid).size()
	column.add_child(UIKit.label(UIKit.fmt("sheet.enclosure_info", [GameState.park.cells_of(uid).size(), residents, ParkService.capacity_of(uid)])))
	column.add_child(UIKit.label(UIKit.t("sheet.enclosure_hint"), "MutedLabel", true))
	for animal: Dictionary in GameState.park.animals_in(uid):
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


func _mirror() -> void:
	ParkService.move_object(uid, GameState.park.objects[uid]["cell"], not GameState.park.is_flipped(uid))


func _remove() -> void:
	var result: Dictionary = ParkService.remove_object(uid)
	if not result.get("ok", false):
		UIKit.toast_error(self, result.get("error", "enclosure_not_empty"))
	_dismiss()


func _dismiss() -> void:
	if _world != null:
		_world.deselect()
	dismissed.emit()
	queue_free()
