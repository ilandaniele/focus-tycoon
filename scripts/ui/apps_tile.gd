class_name AppsTile
extends HomeTile

const HEIGHT := 148.0
const ANIMAL_SIDE := 128.0
const BAR_SIZE := Vector2(300, 12)

var _bar: ProgressBar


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


func refresh() -> void:
	_status.text = AppBlockStatus.summary()
	AppBlockStatus.fill_bar(_bar)
