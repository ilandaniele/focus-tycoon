class_name AnimalTag
extends PanelContainer

const SHOWN_SECONDS := 2.2
const FADE_SECONDS := 0.25
const GAP := 14.0

var _actor: AnimalActor


static func open(parent: Control, actor: AnimalActor, uid: String) -> AnimalTag:
	var tag := AnimalTag.new()
	tag._actor = actor
	tag.theme_type_variation = "CardPanel"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var growth := ParkService.growth_of(uid)
	var column := UIKit.vbox(0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_centered(AnimalNameDialog.label_for(uid)))
	if not growth.is_empty():
		column.add_child(_centered(UIKit.t("growth.%s.%d" % [growth["kind"], growth["stage"]]), "MutedLabel"))
	tag.add_child(column)
	parent.add_child(tag)
	return tag


static func _centered(text: String, variation: String = "") -> Label:
	var label := UIKit.label(text, variation)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _ready() -> void:
	reset_size()
	_follow()
	var tween := create_tween()
	tween.tween_interval(SHOWN_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if not is_instance_valid(_actor):
		queue_free()
		return
	var head := _actor.get_global_transform_with_canvas() * Vector2(0, -_actor.tag_height())
	var free_space := (get_parent_control().size - size).max(Vector2.ZERO)
	position = (head - Vector2(size.x / 2.0, size.y + GAP)).clamp(Vector2.ZERO, free_space)
