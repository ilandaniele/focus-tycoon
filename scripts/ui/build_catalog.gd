class_name BuildCatalog
extends ScreenBase

signal placement_requested(item_id: String)
signal adopt_requested(species_id: String)
signal draw_requested(item_id: String)

const TABS: Array[String] = ["build", "animals", "park"]
const CATEGORIES: Array[String] = ["plant", "path", "decor", "building", "enclosure"]
const PARK_STYLES: Array[String] = ["zoo", "forest"]
const ENCLOSURE_WAYS: Array[String] = ["ready", "own"]
const LIST_FADE_SECONDS := 0.18
const MAX_WIDTH := 1280.0

var _tab: String = "build"
var _category: String = "plant"
var _enclosure_way: String = "ready"
var _animate_list := false


func _max_width() -> float:
	return MAX_WIDTH


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.build"))
	_root.add_child(UIKit.segmented(_options("build.tab.", TABS), _tab, _set_tab))
	if _tab == "build":
		_root.add_child(UIKit.chips(_options("cat.", CATEGORIES), _category, _set_category, "FilterChip"))
		if _category == "enclosure":
			_root.add_child(UIKit.segmented(_options("build.way.", ENCLOSURE_WAYS), _enclosure_way, _set_enclosure_way))
	var column := _add_scroll_body()
	if _tab == "park":
		_add_style(column)
	if _animate_list:
		_fade_in(column)
	var cards := CatalogCard.grid(column)
	match _tab:
		"build":
			_fill_build(cards)
		"animals":
			_fill_animals(cards)
		"park":
			_fill_park(cards)


func _options(prefix: String, ids: Array[String]) -> Array:
	var options: Array = []
	for id in ids:
		options.append({"id": id, "text": UIKit.t(prefix + id)})
	return options


func show_animals() -> void:
	_set_tab("animals")


func _set_tab(tab: String) -> void:
	_tab = tab
	_rebuild_animated()


func _set_category(category: String) -> void:
	_category = category
	_rebuild_animated()


func _set_enclosure_way(way: String) -> void:
	_enclosure_way = way
	_rebuild_animated()


func _is_drawing_own() -> bool:
	return _category == "enclosure" and _enclosure_way == "own"


func _rebuild_animated() -> void:
	_animate_list = true
	_rebuild()
	_animate_list = false


func _fade_in(column: Control) -> void:
	column.modulate.a = 0.0
	var tween := column.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(column, "modulate:a", 1.0, LIST_FADE_SECONDS)


func _choose_item(item_id: String) -> void:
	if _is_drawing_own():
		draw_requested.emit(item_id)
	else:
		placement_requested.emit(item_id)


func _choose_species(species_id: String) -> void:
	adopt_requested.emit(species_id)


func _fill_build(cards: GridContainer) -> void:
	var gifts_reached: int = Economy.rewards()["reached"]
	for item: Dictionary in Config.items_in(_category):
		var id: String = item["id"]
		var reason := ""
		var entitlement := Config.required_entitlement(item)
		if not entitlement.is_empty() and not Platform.store.has_entitlement(entitlement):
			reason = UIKit.t("error.premium_required" if item["premium"] else "error.pack_required")
		elif Config.gift_number(item) > gifts_reached:
			reason = UIKit.fmt("rewards.gift", [Config.gift_number(item)])
		var cost: Dictionary = ParkService.cell_cost(id) if _is_drawing_own() else item["cost"]
		CatalogCard.add(cards, UIKit.t("item." + id), _item_detail(item), cost, int(item["unlock_level"]), _choose_item.bind(id), ArtRegistry.item_thumbnail(id), reason)


func _item_detail(item: Dictionary) -> String:
	if _is_drawing_own():
		return UIKit.fmt("build.own_detail", [UIKit.t("biome." + str(item["biome"]))])
	var size: Array = item["size"]
	var detail := "%dx%d" % [int(size[0]), int(size[1])]
	if item["category"] == "enclosure":
		detail += " - " + UIKit.fmt("build.enclosure_detail", [UIKit.t("biome." + str(item["biome"])), int(item["capacity"])])
	return detail


func _fill_animals(cards: GridContainer) -> void:
	for species: Dictionary in Config.species_by_unlock():
		var id: String = species["id"]
		var reason := ""
		if ParkService.enclosures_for(id).is_empty():
			reason = UIKit.t("error.no_enclosure")
		var detail := UIKit.t("biome." + str(species["biome"]))
		CatalogCard.add(cards, UIKit.t("species." + id), detail, species["cost"], int(species["unlock_level"]), _choose_species.bind(id), ArtRegistry.species_thumbnail(id), reason)


func _add_style(column: VBoxContainer) -> void:
	var style: String = GameState.settings["park_style"]
	var card := UIKit.card(column)
	card.add_child(UIKit.label(UIKit.t("park_style.title"), "HeaderLabel"))
	card.add_child(UIKit.segmented(_options("park_style.", PARK_STYLES), style, _set_style))
	card.add_child(UIKit.label(UIKit.t("park_style.%s_help" % style), "MutedLabel", true))


func _set_style(style: String) -> void:
	GameState.set_setting("park_style", style)
	_rebuild()


func _fill_park(cards: GridContainer) -> void:
	for expansion: Dictionary in Config.expansions:
		var id: String = expansion["id"]
		var size: int = expansion["size"]
		var reason := UIKit.t("build.owned") if size <= GameState.park.unlocked_size else ""
		CatalogCard.add(cards, UIKit.t("item." + id), "%dx%d" % [size, size], expansion["cost"], int(expansion["unlock_level"]), _buy_expansion.bind(id), ArtRegistry.get_texture("scenery/" + id), reason)


func _buy_expansion(id: String) -> void:
	var result: Dictionary = ParkService.buy_expansion(id)
	if result.get("ok", false):
		UIKit.toast(self, UIKit.t("build.expanded"))
	else:
		UIKit.toast_error(self, result.get("error", "insufficient_funds"))
	_rebuild()
