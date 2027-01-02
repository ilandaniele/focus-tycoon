class_name SummaryDialog
extends RefCounted


static func show_entries(from: Node, entries: Array) -> ModalDialog:
	var summary := SessionSummary.build(entries)
	var minutes: int = summary["minutes"]
	var rewards: Dictionary = summary["rewards"]
	var dialog := ModalDialog.open(from, UIKit.t(summary["title_key"]))
	if minutes > 0:
		dialog.body.add_child(_centered(UIKit.fmt("summary.minutes_one" if minutes == 1 else "summary.minutes", [minutes]), "HeaderLabel"))
	var chest: RewardChest = null
	if rewards.has("coins") or rewards.has("nature"):
		chest = RewardChest.new().setup(dialog, rewards)
		dialog.body.add_child(chest)
	else:
		for key: String in rewards:
			dialog.body.add_child(_reward_line(key, int(rewards[key])))
	_add_grown(dialog, int(rewards.get("xp", 0)))
	dialog.body.add_child(_centered(UIKit.t(summary["message_key"]), "MutedLabel"))
	if summary["capped"]:
		dialog.body.add_child(_centered(UIKit.t("summary.cap_hint"), "MutedLabel"))
	var next := dialog.add_button(UIKit.t("ui.continue"), true)
	if chest != null:
		next.visible = false
		chest.opened.connect(next.show)
	for index in dialog.body.get_child_count():
		Juice.enter(dialog.body.get_child(index), index)
	return dialog


static func _add_grown(dialog: ModalDialog, xp: int) -> void:
	var grown := ParkService.grown_with(xp)
	for kind: String in grown:
		var count: int = grown[kind]
		if count > 0:
			var key := "summary.grew_%s" % kind
			dialog.body.add_child(_centered(UIKit.fmt(key + "_one" if count == 1 else key, [count]), ""))


static func _centered(text: String, variation: String) -> Label:
	var node := UIKit.label(text, variation, true)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


static func _reward_line(kind: String, amount: int) -> Label:
	var format := "+%d " + UIKit.t("ui.res." + kind)
	var line := _centered(format % amount, "HeaderLabel")
	if not UIKit.reduce_motion():
		line.ready.connect(UIKit.count_up.bind(line, 0, amount, func(value: int) -> String: return format % value))
	return line
