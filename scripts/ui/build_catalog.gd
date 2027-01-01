class_name BuildCatalog
extends ScreenBase

signal placement_requested(item_id: String)
signal adopt_requested(species_id: String)
signal draw_requested(item_id: String)
signal carry_requested(kind: String, id: String, screen_pos: Vector2)

const TABS: Array[String] = ["build", "animals", "park"]
const SHELVES: Array[String] = ["plant", "path", "water", "decor", "building", "fun", "enclosure"]
const PARK_STYLES: Array[String] = ["zoo", "forest"]
const ENCLOSURE_WAYS: Array[String] = ["ready", "own"]
const FADE_SECONDS := 0.18
const PULL_OUT := 28.0
const MIN_STEEPNESS := 0.5
const MAX_WIDTH := 1280.0

var place := {"tab": "build", "category": "plant", "way": "ready"}

var _animate_list := false
var _cards: Dictionary = {}
var _pressed_at := Vector2.ZERO


func backdrop() -> Backdrop:
	return Backdrop.LIVE


func show_item(id: String) -> void:
	if Config.species.has(id):
		place["tab"] = "animals"
	else:
		place = {"tab": "build", "category": Config.shelf_of(Config.item(id)), "way": "ready"}
	_rebuild_animated()
	_bring_into_view.call_deferred(id)


func return_to(last_place: Dictionary) -> void:
	place = last_place
	_rebuild()


func card_for(id: String) -> Control:
	return _cards.get(id)


func _add_frame(content: VBoxContainer) -> void:
	add_backdrop()
	var panel := PanelContainer.new()
	panel.theme_type_variation = "SheetPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var area := SafeArea.current(get_viewport())
	var margin := SideMargins.new(MAX_WIDTH, 20 + area["left"], 20 + area["right"])
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20 + int(area["bottom"]))
	panel.add_child(margin)
	margin.add_child(content)


func _build(container: VBoxContainer) -> void:
	_cards.clear()
	container.add_child(_tabs_row())
	match place["tab"]:
		"build":
			container.add_child(UIKit.chips(_options("cat.", _shelves()), place["category"], _go.bind("category"), "FilterChip"))
			if place["category"] == "enclosure":
				container.add_child(UIKit.segmented(_options("build.way.", ENCLOSURE_WAYS), place["way"], _go.bind("way")))
			_show_cards(container, _build_entries())
		"animals":
			container.add_child(UIKit.label(UIKit.t("build.animals_hint"), "MutedLabel", true))
			_show_cards(container, _animal_entries())
		"park":
			container.add_child(UIKit.segmented(_options("park_style.", PARK_STYLES), GameState.settings["park_style"], _set_style))
			container.add_child(UIKit.label(UIKit.t("park_style.%s_help" % GameState.settings["park_style"]), "MutedLabel", true))
			_show_cards(container, _park_entries())


func _shelves() -> Array[String]:
	var shelves: Array[String] = []
	if not Seasons.current(Config.seasons, GameState.today()).is_empty():
		shelves.append("season")
	return shelves + SHELVES


func _tabs_row() -> HBoxContainer:
	var header := UIKit.hbox(10)
	var tabs := UIKit.segmented(_options("build.tab.", TABS), place["tab"], _go.bind("tab"))
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(tabs)
	header.add_child(UIKit.icon_button("close", UIKit.t("ui.close"), _request_close))
	return header


func _options(prefix: String, ids: Array[String]) -> Array:
	return ids.map(func(id: String) -> Dictionary: return {"id": id, "text": UIKit.t(prefix + id)})


func _go(value: String, step: String) -> void:
	place[step] = value
	_rebuild_animated()


func _rebuild_animated() -> void:
	_animate_list = true
	_rebuild()
	_animate_list = false


func _show_cards(container: VBoxContainer, entries: Array) -> void:
	var cards := CatalogCard.row(container)
	var ranks := entries.map(CatalogCard.rank)
	var order := range(entries.size())
	order.sort_custom(func(a: int, b: int) -> bool: return a < b if ranks[a] == ranks[b] else ranks[a] < ranks[b])
	for index: int in order:
		var entry: Dictionary = entries[index]
		var card := CatalogCard.add(cards, entry)
		_cards[entry["id"]] = card
		if CatalogCard.is_available(entry) and entry.has("kind"):
			card.get_child(-1).gui_input.connect(_on_card_input.bind(entry["kind"], entry["id"]))
	if _animate_list:
		cards.modulate.a = 0.0
		cards.create_tween().tween_property(cards, "modulate:a", 1.0, FADE_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


func _on_card_input(event: InputEvent, kind: String, id: String) -> void:
	if event is InputEventMouseButton and event.pressed:
		_pressed_at = event.global_position
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var pull: Vector2 = _pressed_at - event.global_position
		if pull.y > PULL_OUT and pull.y > absf(pull.x) * MIN_STEEPNESS:
			carry_requested.emit(kind, id, event.global_position)


func _bring_into_view(id: String) -> void:
	var card := card_for(id)
	if card != null:
		(card.get_parent().get_parent() as ScrollContainer).ensure_control_visible(card)


func _is_drawing_own() -> bool:
	return place["category"] == "enclosure" and place["way"] == "own"


func _build_entries() -> Array:
	var open := Seasons.current(Config.seasons, GameState.today())
	return Config.items_on(place["category"]).filter(func(item: Dictionary) -> bool:
		return not item.has("season") or open.has(item["season"])).map(_item_entry)


func _item_entry(item: Dictionary) -> Dictionary:
	var id: String = item["id"]
	var is_own := _is_drawing_own()
	var entry := {
		"id": id, "title": UIKit.t("item." + id), "detail": _item_detail(item),
		"cost": ParkService.cell_cost(id) if is_own else item["cost"],
		"unlock_level": item["unlock_level"], "picture": ArtRegistry.item_thumbnail(id),
		"blocked": _item_block(item),
		"action": (draw_requested if is_own else placement_requested).emit.bind(id),
	}
	if not is_own:
		entry["kind"] = "item"
	return entry


func _item_block(item: Dictionary) -> String:
	var reason := ParkService.block_reason(item)
	if reason == "gift_locked":
		return UIKit.fmt("rewards.gift", [Config.gift_number(item)])
	return "" if reason == "" else UIKit.t("error." + reason)


func _item_detail(item: Dictionary) -> String:
	if _is_drawing_own():
		return UIKit.fmt("build.own_detail", [UIKit.t("biome." + str(item["biome"]))])
	if item.has("season"):
		return UIKit.t("season." + item["season"])
	if item["category"] == "enclosure":
		return UIKit.fmt("build.enclosure_detail", [UIKit.t("biome." + str(item["biome"])), int(item["capacity"])])
	return ""


func _animal_entries() -> Array:
	return Config.species_by_unlock().map(func(species: Dictionary) -> Dictionary:
		var id: String = species["id"]
		var entry := {
			"id": id, "kind": "species", "title": UIKit.t("species." + id), "detail": "",
			"cost": species["cost"], "unlock_level": species["unlock_level"],
			"picture": ArtRegistry.species_thumbnail(id), "action": adopt_requested.emit.bind(id),
		}
		if ParkService.enclosures_for(id).is_empty() and Economy.level() >= int(species["unlock_level"]):
			var home: String = ParkService.home_item(species["biome"])["id"]
			entry["blocked"] = UIKit.fmt("build.needs_home", [UIKit.t("item." + home)])
			entry["detour"] = show_item.bind(home)
		return entry)


func _park_entries() -> Array:
	return Config.expansions.map(func(expansion: Dictionary) -> Dictionary:
		var id: String = expansion["id"]
		var size := int(expansion["size"])
		return {
			"id": id, "title": UIKit.t("item." + id), "detail": "%dx%d" % [size, size],
			"cost": expansion["cost"], "unlock_level": expansion["unlock_level"],
			"picture": ArtRegistry.get_texture("scenery/" + id), "action": _buy_expansion.bind(id),
			"blocked": UIKit.t("build.owned") if size <= GameState.park.unlocked_size else "",
		})


func _set_style(style: String) -> void:
	GameState.set_setting("park_style", style)
	_rebuild()


func _buy_expansion(id: String) -> void:
	var result: Dictionary = ParkService.buy_expansion(id)
	if result.get("ok", false):
		UIKit.toast(self, UIKit.t("build.expanded"))
	else:
		UIKit.toast_error(self, result.get("error", "insufficient_funds"))
	_rebuild()
