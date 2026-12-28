class_name SpeciesCollection
extends VBoxContainer

const PICTURE_SIZE := 92.0
const CELL_WIDTH := 116.0
const MISSING_TINT := Color(0.24, 0.2, 0.17, 0.28)


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var owned := owned_species()
	var groups := _species_by_biome()
	for biome: String in groups:
		_add_biome(biome, groups[biome], owned)


static func owned_species() -> Dictionary:
	var owned: Dictionary = {}
	for animal: Dictionary in GameState.park.animals.values():
		owned[animal["species_id"]] = true
	return owned


func _species_by_biome() -> Dictionary:
	var groups: Dictionary = {}
	for species: Dictionary in Config.species_by_unlock():
		groups.get_or_add(species["biome"], []).append(species)
	return groups


func _add_biome(biome: String, group: Array, owned: Dictionary) -> void:
	var found := group.filter(func(species: Dictionary) -> bool: return owned.has(species["id"])).size()
	var header := UIKit.hbox(12)
	header.add_child(UIKit.label(UIKit.t("biome." + biome), "HeaderLabel", true))
	header.add_child(UIKit.label(UIKit.progress_text(found, group.size()), "MutedLabel"))
	add_child(header)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 12)
	for species: Dictionary in group:
		flow.add_child(_badge(species, owned.has(species["id"])))
	add_child(flow)


func _badge(species: Dictionary, owned: bool) -> VBoxContainer:
	var id: String = species["id"]
	var column := UIKit.vbox(2)
	column.custom_minimum_size.x = CELL_WIDTH * float(GameState.settings.get("text_scale", 1.0))
	var picture := UIKit.picture(ArtRegistry.species_thumbnail(id), PICTURE_SIZE)
	picture.self_modulate = Color.WHITE if owned else MISSING_TINT
	column.add_child(picture)
	var caption := UIKit.t("species." + id) if owned else UIKit.fmt("hud.level", [int(species["unlock_level"])])
	var label := UIKit.label(caption, "MutedLabel")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(label)
	return column
