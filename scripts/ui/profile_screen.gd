class_name ProfileScreen
extends ScreenBase

const DEBUG_STEPS: Array[Dictionary] = [
	{"label": "profile.debug_5min", "seconds": 300},
	{"label": "profile.debug_1h", "seconds": 3600},
]
const TABS: Array[String] = ["collection", "settings"]

var _tab := "collection"


func _max_width() -> float:
	return WIDE_SHEET


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.profile"))
	var options := TABS.map(func(tab: String) -> Dictionary: return {"id": tab, "text": UIKit.t("profile.tab." + tab)})
	_root.add_child(UIKit.segmented(options, _tab, _set_tab))
	var column := _add_scroll_body()
	if _tab == "collection":
		_add_overview(column)
	else:
		_add_settings(column)


func _set_tab(tab: String) -> void:
	_tab = tab
	_scroll = null
	_rebuild()


func _add_settings(column: VBoxContainer) -> void:
	column.add_child(SettingsPanel.new())
	column.add_child(UIKit.button(UIKit.t("profile.restore"), _restore))
	if Platform.store.redeems_codes():
		column.add_child(UIKit.button(UIKit.t("redeem.open"), RedeemDialog.open.bind(self)))
	_add_credits(column)
	if OS.is_debug_build():
		_add_debug(column)


func _add_overview(column: VBoxContainer) -> void:
	var card := UIKit.card(column)
	card.add_child(UIKit.label(UIKit.fmt("hud.level", [Economy.level()]), "TitleLabel"))
	card.add_child(UIKit.label(UIKit.fmt("profile.objects", [GameState.park.objects.size()]), "", true))
	var found := SpeciesCollection.owned_species().size()
	card.add_child(UIKit.label(UIKit.fmt("profile.species_found", [found, Config.species.size()]), "", true))
	UIKit.card(column).add_child(SpeciesCollection.new())


func _add_credits(column: VBoxContainer) -> void:
	var card := UIKit.card(column)
	card.add_child(UIKit.section_title(UIKit.t("profile.credits")))
	card.add_child(UIKit.label(UIKit.t("profile.credits_body"), "MutedLabel", true))
	card.add_child(UIKit.label(UIKit.t("profile.credits_art"), "MutedLabel", true))
	card.add_child(UIKit.label(UIKit.t("profile.disclaimer"), "MutedLabel", true))


func _add_debug(column: VBoxContainer) -> void:
	for step in DEBUG_STEPS:
		column.add_child(UIKit.button(UIKit.t(step["label"]), _advance_clock.bind(int(step["seconds"]))))
	column.add_child(UIKit.button(UIKit.t("profile.debug_benchmark"), GameState.start_benchmark))


func _restore() -> void:
	Platform.store.restore()
	UIKit.toast(self, UIKit.t("profile.restored"))


func _advance_clock(seconds: int) -> void:
	GameState.debug_offset_s += seconds
	FocusService.tick_now()
