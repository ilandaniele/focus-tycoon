class_name RewardsScreen
extends ScreenBase

const BAR_HEIGHT := 18.0
const TROPHY_SIZE := 96.0
const LOCKED_ALPHA := 0.45


func _build(_container: VBoxContainer) -> void:
	_add_header(UIKit.t("hud.rewards"))
	var column := _add_scroll_body()
	var track := Economy.rewards()
	_add_track(UIKit.card(column), track)
	_add_trophies(UIKit.card(column), track)
	_add_sources(UIKit.card(column))
	_add_achievements(UIKit.card(column))


func _add_track(card: VBoxContainer, track: Dictionary) -> void:
	card.add_child(UIKit.label(UIKit.fmt("rewards.points", [track["points"]]), "TitleLabel", true))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = track["step"]
	bar.value = track["into"]
	bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	card.add_child(bar)
	var next: int = track["reached"] + 1
	card.add_child(UIKit.label(UIKit.fmt("rewards.next", [track["missing"], next]), "", true))
	card.add_child(UIKit.cost_row(RewardsTrack.gift(Config.rewards, next)))
	if track["pending"] > 0:
		card.add_child(UIKit.primary_button(UIKit.fmt("rewards.open", [track["pending"]]), _claim))


func _add_trophies(card: VBoxContainer, track: Dictionary) -> void:
	card.add_child(UIKit.section_title(UIKit.t("rewards.trophies")))
	card.add_child(UIKit.label(UIKit.t("rewards.trophies_body"), "MutedLabel", true))
	var row := UIKit.hbox(8)
	card.add_child(row)
	for item: Dictionary in Config.gift_items():
		row.add_child(_trophy(item, Config.gift_number(item) <= track["reached"]))


func _trophy(item: Dictionary, unlocked: bool) -> VBoxContainer:
	var cell := UIKit.vbox(4)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var picture := UIKit.picture(ArtRegistry.item_thumbnail(item["id"]), TROPHY_SIZE)
	picture.modulate.a = 1.0 if unlocked else LOCKED_ALPHA
	cell.add_child(picture)
	var state := UIKit.t("rewards.unlocked") if unlocked else UIKit.fmt("rewards.gift", [Config.gift_number(item)])
	for text: String in [UIKit.t("item." + item["id"]), state]:
		var caption := UIKit.label(text, "MutedLabel", true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
	return cell


func _add_sources(card: VBoxContainer) -> void:
	var bonus: Dictionary = Config.rewards["bonus_points"]
	card.add_child(UIKit.section_title(UIKit.t("rewards.how")))
	card.add_child(UIKit.label(UIKit.t("rewards.how_xp"), "", true))
	for kind: String in bonus:
		card.add_child(UIKit.label(UIKit.fmt("rewards.how_" + kind, [int(bonus[kind])]), "", true))
	card.add_child(UIKit.label(UIKit.t("rewards.no_expiry"), "MutedLabel", true))


func _add_achievements(card: VBoxContainer) -> void:
	card.add_child(UIKit.section_title(UIKit.t("rewards.achievements")))
	for entry: Dictionary in Economy.achievements():
		var row := UIKit.hbox(10)
		row.add_child(UIKit.label(UIKit.t("ach." + entry["id"]), "", true))
		row.add_child(UIKit.label(_achievement_state(entry), "MutedLabel"))
		card.add_child(row)
		var garden := Gardens.items_for_metric(Config.gardens, entry["metric"])
		if not garden.is_empty():
			var names := garden.map(func(item_id: String) -> String: return UIKit.t("item." + item_id))
			card.add_child(UIKit.label(", ".join(names), "MutedLabel", true))


func _achievement_state(entry: Dictionary) -> String:
	if entry["earned"]:
		return UIKit.t("rewards.earned")
	var progress := UIKit.progress_text(int(entry["current"]), int(entry["target"]))
	return progress + " min" if entry["metric"] == "focus_minutes_total" else progress


func _claim() -> void:
	var result := Economy.claim_gifts()
	if result["ok"]:
		UIKit.toast(self, UIKit.fmt("rewards.received", [UIKit.cost_text(result["reward"])]))
		Juice.celebrate(self)
	_rebuild()
