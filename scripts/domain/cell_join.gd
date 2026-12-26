class_name CellJoin
extends RefCounted

const MASK_COUNT := 16


static func groups(park: ParkModel, catalog: Dictionary, field: String) -> Dictionary:
	var result: Dictionary = {}
	for entry: Dictionary in park.objects.values():
		var group: String = catalog[entry["item_id"]].get(field, "")
		if group != "":
			for cell in park.cells_of(entry["uid"]):
				result[cell] = group
	return result


static func mask(cell: Vector2i, cells: Dictionary) -> int:
	var joined := 0
	for bit in ParkModel.STEPS.size():
		if cells.get(cell + ParkModel.STEPS[bit], "") == cells[cell]:
			joined |= 1 << bit
	return joined
