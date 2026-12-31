class_name FocusRun
extends VBoxContainer

signal tint_requested(color: Color)

const RING_SIZE := 460.0
const MORNING := Color("FFEFD0")
const MORNING_TRACK := Color("F6DBA6")

var _ring: ProgressRing
var _time: Label
var _mode: Label
var _cycle: Label
var _prize: Label
var _plant: GrowingPlant
var _pause: Button
var _skip: Button
var _end: Button


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 18)
	_mode = UIKit.label("", "TitleLabel")
	_cycle = UIKit.label("", "MutedLabel")
	for label: Label in [_mode, _cycle]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
	_ring = ProgressRing.new()
	_ring.custom_minimum_size = Vector2(RING_SIZE, RING_SIZE)
	_ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_ring)
	_time = UIKit.label("", "BigLabel")
	_time.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ring.add_child(_time)
	_prize = UIKit.label("", "MutedLabel", true)
	_prize.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prize)
	_plant = GrowingPlant.new(GrowingPlant.choose(Economy.level(), str(GameState.timer.to_dict()["session_id"])))
	add_child(_plant)
	_pause = UIKit.primary_button("", _toggle_pause)
	_skip = UIKit.secondary_button(UIKit.t("focus.skip_break"), FocusService.skip_break)
	_end = UIKit.button(UIKit.t("focus.end_now"), _confirm_end)
	for button: Button in [_pause, _skip, _end]:
		add_child(button)
	if not GameState.settings.get("battery_saver", false):
		Platform.keep_screen_on(true)
	FocusService.ticked.connect(_on_ticked)
	FocusService.phase_changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	Platform.keep_screen_on(false)


func _refresh(_state: int = 0) -> void:
	var state: int = FocusService.state()
	var in_break := state == FocusTimer.State.BREAK
	var paused := state == FocusTimer.State.PAUSED
	var plan: Dictionary = GameState.timer.to_dict()
	var cycles: int = plan.get("cycles", 1)
	_mode.text = UIKit.t("focus.break_title") if in_break else UIKit.t("mode." + str(plan.get("mode", "")))
	_cycle.text = UIKit.fmt("focus.cycle", [plan.get("cycle", 1), cycles]) if cycles > 1 else ""
	_cycle.visible = cycles > 1
	_pause.text = UIKit.t("focus.resume" if paused else "focus.pause")
	_pause.visible = not in_break
	_skip.visible = in_break
	_ring.color = ThemeFactory.LAVENDER if in_break else ThemeFactory.SUN
	_ring.track = ThemeFactory.SAND_DARK if in_break else MORNING_TRACK
	_prize.visible = not in_break
	_prize.text = UIKit.t("away.paused_reason") if FocusService.paused_by_absence else _prize_text(plan)
	tint_requested.emit(ThemeFactory.LAVENDER.lightened(0.6) if in_break else MORNING)
	_on_ticked(FocusService.remaining_s())


func _on_ticked(remaining_s: int) -> void:
	_time.text = UIKit.mmss(remaining_s)
	_ring.progress = 1.0 - float(remaining_s) / float(maxi(_phase_total_s(), 1))
	_plant.grow(1.0 if FocusService.state() == FocusTimer.State.BREAK else _ring.progress)


func _phase_total_s() -> int:
	var plan: Dictionary = GameState.timer.to_dict()
	var minutes: int = plan.get("break_min" if FocusService.state() == FocusTimer.State.BREAK else "planned_min", 0)
	return minutes * 60


func _prize_text(plan: Dictionary) -> String:
	var minutes: float = plan.get("planned_min", 0)
	var rewarded: float = Economy.day_metrics(GameState.today())["focus_minutes"]
	var reward := FocusService.reward_for(str(plan.get("mode", "")), minutes, true, rewarded)
	var text := UIKit.fmt("focus.prize", [UIKit.cost_text(reward)])
	if minutes < float(Config.rewards["surprise"]["min_minutes"]):
		return text
	return "%s\n%s" % [text, UIKit.t("focus.prize_surprise")]


func _toggle_pause() -> void:
	if FocusService.state() == FocusTimer.State.PAUSED:
		FocusService.resume()
	else:
		FocusService.pause()


func _confirm_end() -> void:
	EndSessionDialog.open(self, FocusService.interrupt)
