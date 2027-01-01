class_name ObjectivesCard
extends PanelContainer

signal claimed(reward: Dictionary)

var _body: VBoxContainer


static func summary() -> String:
	var entries: Array = Economy.objectives_today()
	var claimed := entries.filter(func(entry: Dictionary) -> bool: return entry.get("claimed", false))
	return UIKit.fmt("hud.objectives", [claimed.size(), entries.size()])


static func has_claimable() -> bool:
	var ready := func(entry: Dictionary) -> bool: return entry.get("done", false) and not entry.get("claimed", false)
	return Economy.objectives_today().any(ready) or Economy.mission_chains().any(ready)


func _ready() -> void:
	theme_type_variation = "CardPanel"
	visible = false
	_body = UIKit.vbox(8)
	add_child(_body)
	Economy.objectives_changed.connect(refresh)


func toggle() -> void:
	visible = not visible
	refresh()


func refresh() -> void:
	UIKit.clear(_body)
	if not visible:
		return
	_body.add_child(UIKit.section_title(UIKit.t("hud.objectives_today")))
	for entry: Dictionary in Economy.objectives_today():
		_body.add_child(_row(_objective_text(entry), entry, _claim.bind(entry.get("id", ""))))
	_body.add_child(UIKit.section_title(UIKit.t("hud.missions")))
	for mission: Dictionary in Economy.mission_chains():
		_body.add_child(_row(_mission_text(mission), mission, _claim_mission.bind(mission["id"])))


func _objective_text(entry: Dictionary) -> String:
	return "%s  %s" % [UIKit.t("obj." + entry.get("id", "")), _progress_text(entry)]


func _mission_text(mission: Dictionary) -> String:
	var title := "%s %d/%d" % [UIKit.t("chain." + mission["id"]), mini(mission["step"] + 1, mission["steps"]), mission["steps"]]
	if mission["finished"]:
		return title
	return "%s: %s  %s" % [title, UIKit.fmt("mission." + mission["metric"], [int(mission["target"])]), _progress_text(mission)]


func _progress_text(entry: Dictionary) -> String:
	return UIKit.progress_text(int(entry.get("current", 0)), int(entry.get("target", 1)))


func _row(text: String, entry: Dictionary, on_claim: Callable) -> HBoxContainer:
	var row := UIKit.hbox(10)
	row.add_child(UIKit.label(text, "", true))
	if entry.get("claimed", false) or entry.get("finished", false):
		row.add_child(UIKit.label(UIKit.t("hud.claimed"), "MutedLabel"))
	elif entry.get("done", false):
		row.add_child(UIKit.primary_button(UIKit.t("hud.claim"), on_claim))
	else:
		row.add_child(UIKit.label(UIKit.cost_text(entry.get("reward", {})), "MutedLabel"))
	return row


func _claim(id: String) -> void:
	var result: Dictionary = Economy.claim_objective(id)
	if not result.get("ok", false):
		UIKit.toast_error(self, result.get("error", "not_done"))
	else:
		_celebrate(result["reward"])
	refresh()


func _claim_mission(chain_id: String) -> void:
	var result: Dictionary = Economy.claim_mission(chain_id)
	if not result.get("ok", false):
		UIKit.toast_error(self, result.get("error", "not_done"))
	else:
		_celebrate(result["reward"])
	refresh()


func _celebrate(reward: Dictionary) -> void:
	Juice.celebrate(self)
	claimed.emit(reward)
