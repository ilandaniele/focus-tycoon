class_name AnimalNameDialog
extends RefCounted


static func open(from: Node, uid: String, on_saved: Callable) -> void:
	if not Platform.store.has_entitlement(StoreService.PREMIUM):
		UIKit.toast(from, UIKit.t("animal_name.premium"))
		return
	var dialog := ModalDialog.open(from, UIKit.t("animal_name.title"))
	var input := LineEdit.new()
	input.text = GameState.park.animal_name(uid)
	input.placeholder_text = UIKit.t("animal_name.placeholder")
	input.max_length = ParkModel.MAX_ANIMAL_NAME
	dialog.body.add_child(input)
	dialog.add_button(UIKit.t("animal_name.save"), true, func() -> void: _save(from, uid, input.text, on_saved))
	dialog.add_button(UIKit.t("feedback.cancel"), false)


static func label_for(uid: String) -> String:
	var species := UIKit.t("species." + str(GameState.park.animals[uid]["species_id"]))
	var animal_name := GameState.park.animal_name(uid)
	return species if animal_name == "" else UIKit.fmt("animal_name.with_species", [animal_name, species])


static func _save(from: Node, uid: String, text: String, on_saved: Callable) -> void:
	var result: Dictionary = ParkService.rename_animal(uid, text)
	if not result["ok"]:
		UIKit.toast_error(from, result["error"])
		return
	on_saved.call()
