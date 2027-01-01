class_name RewardChest
extends VBoxContainer

signal opened

const CHEST_SIZE := 250.0
const TIER_COLORS := {"common": ThemeFactory.INK, "rare": Color("2F7F9E"), "epic": Color("9A4FB5")}
const FIND_SIZE := 150.0
const WOBBLE_PAUSE := 1.1

var _dialog: ModalDialog
var _rewards: Dictionary
var _chest: TextureRect
var _open_button: Button
var _wallet: RewardWallet
var _wobble: Tween


func setup(dialog: ModalDialog, rewards: Dictionary) -> RewardChest:
	_dialog = dialog
	_rewards = rewards
	add_theme_constant_override("separation", 12)
	_wallet = RewardWallet.new(rewards)
	add_child(_wallet)
	_chest = UIKit.picture(ArtRegistry.get_texture("ui/chest_closed"), CHEST_SIZE)
	_chest.mouse_filter = Control.MOUSE_FILTER_STOP
	_chest.gui_input.connect(_on_chest_input)
	add_child(_chest)
	_open_button = UIKit.primary_button(UIKit.t("reward.open"), open)
	add_child(_open_button)
	dialog.closed.connect(_collect_unopened)
	return self


func _ready() -> void:
	if UIKit.reduce_motion():
		return
	_wobble = create_tween().set_loops()
	_wobble.tween_interval(WOBBLE_PAUSE)
	_wobble.tween_callback(func() -> void: Juice.shake(_chest))


func open() -> void:
	if _open_button.disabled:
		return
	_open_button.disabled = true
	if _wobble != null:
		_wobble.kill()
	if not UIKit.reduce_motion():
		await Juice.shake(_chest).finished
	_reveal(Economy.open_surprises() if Economy.has_surprise() else {})


func _on_chest_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		open()


func _collect_unopened() -> void:
	if Economy.has_surprise():
		Economy.open_surprises()


func _reveal(surprise: Dictionary) -> void:
	_open_button.queue_free()
	_chest.texture = ArtRegistry.get_texture("ui/chest_open")
	Juice.bump(_chest)
	Juice.celebrate(_dialog, "fanfare")
	var gains := _rewards.duplicate()
	for resource: String in surprise.get("reward", {}):
		gains[resource] = int(gains.get(resource, 0)) + int(surprise["reward"][resource])
	_wallet.receive(gains, _chest)
	var lines: Array[Control] = [_gains_row(_rewards)]
	if not surprise.is_empty():
		lines.append_array(_surprise_lines(surprise))
	for find: String in surprise.get("finds", []):
		lines.append_array(_find_lines(find))
	for index in lines.size():
		add_child(lines[index])
		Juice.enter(lines[index], index)
	opened.emit()


func _gains_row(gains: Dictionary) -> HBoxContainer:
	var row := UIKit.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for resource: String in gains:
		var pair := UIKit.hbox(8)
		row.add_child(pair)
		if resource != "xp":
			pair.add_child(UIKit.icon_rect(resource))
		var gain := "+%d" % int(gains[resource])
		pair.add_child(UIKit.label(gain if resource != "xp" else "%s %s" % [gain, UIKit.t("ui.res.xp")], "TitleLabel"))
	return row


func _surprise_lines(surprise: Dictionary) -> Array[Control]:
	var title := _centered(UIKit.t("surprise.tier_" + surprise["tier"]), "TitleLabel")
	title.add_theme_color_override("font_color", TIER_COLORS[surprise["tier"]])
	return [title, _gains_row(_positive(surprise["reward"])), _centered(_next_text(), "MutedLabel")]


func _find_lines(find: String) -> Array[Control]:
	var is_item := Config.catalog.has(find)
	var species: String = "" if is_item else GameState.park.animals[find]["species_id"]
	var picture := UIKit.picture(ArtRegistry.item_thumbnail(find) if is_item else ArtRegistry.species_thumbnail(species), FIND_SIZE)
	if not is_item:
		picture.self_modulate = AnimalActor.GOLD
	var text := UIKit.fmt("find.item", [UIKit.t("item." + find)]) if is_item else UIKit.fmt("find.golden", [UIKit.t("species." + species)])
	return [picture, _centered(text, "HeaderLabel"), _centered(UIKit.t("find.where" if is_item else "find.golden_body"), "MutedLabel")]


func _positive(amounts: Dictionary) -> Dictionary:
	var shown := {}
	for resource: String in amounts:
		if int(amounts[resource]) > 0:
			shown[resource] = amounts[resource]
	return shown


func _centered(text: String, variation: String) -> Label:
	var line := UIKit.label(text, variation, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line


func _next_text() -> String:
	var missing := Economy.sessions_until_better_surprise()
	return UIKit.t("surprise.next_one") if missing == 1 else UIKit.fmt("surprise.next", [missing])
