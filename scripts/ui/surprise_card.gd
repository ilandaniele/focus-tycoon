class_name SurpriseCard
extends VBoxContainer

const CHEST_SIZE := 170.0
const TIER_COLORS := {"common": ThemeFactory.INK, "rare": Color("2F7F9E"), "epic": Color("9A4FB5")}

var _dialog: ModalDialog
var _chest: TextureRect
var _open_button: Button


func setup(dialog: ModalDialog) -> SurpriseCard:
	_dialog = dialog
	add_theme_constant_override("separation", 10)
	_chest = UIKit.picture(ArtRegistry.get_texture("ui/chest_closed"), CHEST_SIZE)
	add_child(_chest)
	_open_button = UIKit.primary_button(UIKit.t("surprise.open"), _open)
	add_child(_open_button)
	dialog.closed.connect(Economy.open_surprises)
	return self


func _open() -> void:
	_open_button.disabled = true
	if not UIKit.reduce_motion():
		await Juice.shake(_chest).finished
	_reveal(Economy.open_surprises())


func _reveal(surprise: Dictionary) -> void:
	_open_button.queue_free()
	_chest.texture = ArtRegistry.get_texture("ui/chest_open")
	Juice.bump(_chest)
	Juice.celebrate(_dialog, "coin" if surprise["tier"] == "common" else "fanfare")
	var title := UIKit.label(UIKit.t("surprise.tier_" + surprise["tier"]), "TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", TIER_COLORS[surprise["tier"]])
	var row := UIKit.cost_row(surprise["reward"])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var next := UIKit.label(SurpriseCard.next_text(), "MutedLabel", true)
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines: Array[Control] = [title, row, next]
	for index in lines.size():
		add_child(lines[index])
		Juice.enter(lines[index], index)


static func next_text() -> String:
	var missing := Economy.sessions_until_better_surprise()
	return UIKit.t("surprise.next_one") if missing == 1 else UIKit.fmt("surprise.next", [missing])
