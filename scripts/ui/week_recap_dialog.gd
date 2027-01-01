class_name WeekRecapDialog
extends RefCounted

const CHART_HEIGHT := 230.0
const PICTURE_SIDE := 72.0


## The recap of last week the first time the app opens in a new one. Null when there is nothing to tell.
static func take() -> Dictionary:
	var monday := WeekRecap.week_start(GameState.today())
	var seen: Dictionary = GameState.progress.get("week_seen", {})
	if seen.get("monday", "") == monday:
		return {}
	var park := {"objects": GameState.park.objects.size(), "animals": GameState.park.animals.size()}
	GameState.progress["week_seen"] = park.merged({"monday": monday})
	GameState.mark_dirty()
	if seen.is_empty():
		return {}
	var recap := WeekRecap.build(GameState.focus_sessions, monday, GameState.clock.tz_offset_seconds())
	return {} if recap.is_empty() else recap.merged({"before": seen, "after": park})


static func show_card(from: Node, recap: Dictionary) -> ModalDialog:
	var dialog := ModalDialog.open(from, UIKit.t("week.title"))
	dialog.body.add_child(_centered(time_text(recap["minutes"]), "BigLabel"))
	dialog.body.add_child(_centered(UIKit.fmt("week.sessions", [recap["sessions"]]), "HeaderLabel"))
	var chart := BarChart.new()
	chart.custom_minimum_size = Vector2(0, CHART_HEIGHT)
	chart.days = recap["days"]
	dialog.body.add_child(chart)
	dialog.body.add_child(_growth_row(recap))
	dialog.body.add_child(UIKit.secondary_button(UIKit.t("week.copy"), func() -> void:
		DisplayServer.clipboard_set(share_text(recap))
		UIKit.toast(dialog, UIKit.t("week.copied"))))
	dialog.add_button(UIKit.t("ui.continue"), true)
	Juice.celebrate(dialog, "fanfare")
	return dialog


static func time_text(minutes: int) -> String:
	if minutes < 60:
		return UIKit.fmt("ui.minutes", [minutes])
	return "%s %s" % [UIKit.fmt("ui.hours", [floori(minutes / 60.0)]), UIKit.fmt("ui.minutes", [minutes % 60])]


static func share_text(recap: Dictionary) -> String:
	return UIKit.fmt("week.share", [time_text(recap["minutes"]), recap["sessions"], int(recap["after"]["objects"]), int(recap["after"]["animals"])])


static func _growth_row(recap: Dictionary) -> HBoxContainer:
	var row := UIKit.hbox(12)
	for entry: Array in [["objects", ArtRegistry.item_thumbnail("tree_oak")], ["animals", ArtRegistry.species_thumbnail("rabbit")]]:
		var cell := UIKit.hbox(8)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(UIKit.picture(entry[1], PICTURE_SIDE))
		cell.add_child(UIKit.label("%d → %d" % [int(recap["before"][entry[0]]), int(recap["after"][entry[0]])], "HeaderLabel"))
		row.add_child(cell)
	return row


static func _centered(text: String, variation: String) -> Label:
	var line := UIKit.label(text, variation, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
