class_name AppsTile
extends HomeTile

const HEIGHT := 148.0
const ANIMAL_SIDE := 128.0
const BAR_SIZE := Vector2(300, 12)
const CLOSE_SIDE := 60.0
const CLOSE_MARGIN := 10.0
const CLOSE_ICON_SIDE := 24
const LEAVE_SECONDS := 0.14

var _bar: ProgressBar
var _close: Button


func _init(on_press: Callable) -> void:
	super(AppBlockStatus.TONE, AppBlockStatus.ANIMAL, ANIMAL_SIDE, HEIGHT * ThemeFactory.text_scale(), on_press)


func _ready() -> void:
	_add_scene(UIKit.t("app_block.tile"))
	_column.add_theme_constant_override("separation", 4)
	_bar = AppBlockStatus.usage_bar()
	_bar.custom_minimum_size = BAR_SIZE
	_column.add_child(_bar)
	Platform.app_blocker.selection_changed.connect(refresh.unbind(1))
	Platform.app_blocker.permissions_changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_VISIBILITY_CHANGED] and _bar != null and is_visible_in_tree():
		refresh()


## Adds a cross in the corner. The tile leaves on its own and then says so.
func add_close(on_closed: Callable) -> void:
	_close = UIKit.button("", _leave.bind(on_closed), "TileCloseButton")
	_close.mouse_filter = Control.MOUSE_FILTER_STOP
	_close.icon = UIKit.white_icon("close")
	_close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_close.tooltip_text = UIKit.t("app_block.hide_tile")
	_close.custom_minimum_size = Vector2.ONE * CLOSE_SIDE
	_close.add_theme_constant_override("icon_max_width", CLOSE_ICON_SIDE)
	_close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, CLOSE_MARGIN)
	add_child(_close)
	_animal_inset = CLOSE_SIDE + CLOSE_MARGIN


func _leave(on_closed: Callable) -> void:
	if UIKit.reduce_motion():
		on_closed.call()
		return
	create_tween().tween_property(self, "modulate:a", 0.0, LEAVE_SECONDS).finished.connect(on_closed)


func refresh() -> void:
	_status.text = AppBlockStatus.summary()
	AppBlockStatus.fill_bar(_bar)
