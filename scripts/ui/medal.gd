class_name Medal
extends MarginContainer

signal chosen

const SIDE := 148.0
const PICTURE_SHARE := 0.46
const PICTURE_TOP := 0.33
const LOCKED := Color(0.62, 0.58, 0.72, 0.75)
const SILHOUETTE := Color(0.25, 0.19, 0.36, 0.5)
const BAR_HEIGHT := 12.0


static func art(entry: Dictionary) -> Control:
	var disc := UIKit.picture(ArtRegistry.get_texture("ui/medal"), SIDE)
	disc.self_modulate = Color.WHITE if entry["earned"] else LOCKED
	var picture := UIKit.picture(_picture(entry["icon"]), SIDE * PICTURE_SHARE)
	picture.size = Vector2.ONE * SIDE * PICTURE_SHARE
	picture.position = Vector2(SIDE * (1.0 - PICTURE_SHARE) / 2.0, SIDE * PICTURE_TOP)
	picture.self_modulate = Color.WHITE if entry["earned"] else SILHOUETTE
	var frame := Control.new()
	frame.custom_minimum_size = Vector2.ONE * SIDE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disc.size = Vector2.ONE * SIDE
	frame.add_child(disc)
	frame.add_child(picture)
	return frame


static func progress_of(entry: Dictionary) -> String:
	if entry["earned"]:
		return UIKit.t("rewards.earned")
	var progress := UIKit.progress_text(int(entry["current"]), int(entry["target"]))
	return progress + " min" if entry["metric"] == "focus_minutes_total" else progress


static func _picture(icon: String) -> Texture2D:
	if Config.catalog.has(icon):
		return ArtRegistry.item_thumbnail(icon)
	return ArtRegistry.species_thumbnail(icon) if Config.species.has(icon) else UIKit.icon(icon)


func setup(entry: Dictionary) -> Medal:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	var column := UIKit.vbox(6)
	add_child(column)
	column.add_child(art(entry))
	for line: Array in [[UIKit.t("ach." + entry["id"]), ""], [progress_of(entry), "MutedLabel"]]:
		var caption := UIKit.label(line[0], line[1], true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)
	if not entry["earned"]:
		column.add_child(UIKit.gap_bar(float(entry["current"]) / float(entry["target"]), BAR_HEIGHT))
	add_child(CatalogCard.tap_area(self, UIKit.t("ach." + entry["id"]), chosen.emit))
	return self
