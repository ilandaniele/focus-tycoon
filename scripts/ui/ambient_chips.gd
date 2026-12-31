class_name AmbientChips
extends RefCounted

const CURRENT_META := "ambient_id"


static func create(saved_id: String, on_select: Callable, variation: String) -> ChipGroup:
	var has_premium := _has_premium()
	var initial := SoundLibrary.playable_ambient(saved_id, has_premium)
	var group := ChipGroup.new().setup(_options(has_premium), initial, variation)
	group.set_meta(CURRENT_META, initial)
	group.selected.connect(_on_selected.bind(group, on_select))
	return group


static func _options(has_premium: bool) -> Array:
	var options: Array = [{"id": "none", "text": UIKit.t("focus.ambient.none")}]
	for id in SoundLibrary.AMBIENT_IDS:
		var icon := "lock" if SoundLibrary.is_ambient_locked(id, has_premium) else ""
		options.append({"id": id, "text": UIKit.t("focus.ambient." + id), "icon": icon})
	return options


static func _on_selected(id: String, group: ChipGroup, on_select: Callable) -> void:
	if SoundLibrary.is_ambient_locked(id, _has_premium()):
		group.select(group.get_meta(CURRENT_META))
		UIKit.toast_error(group, "premium_required")
		return
	group.set_meta(CURRENT_META, id)
	on_select.call(id)


static func _has_premium() -> bool:
	return Platform.store.has_entitlement(StoreService.PREMIUM)
