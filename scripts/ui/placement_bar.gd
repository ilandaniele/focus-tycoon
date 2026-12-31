class_name PlacementBar
extends PanelContainer

signal confirmed
signal cancelled
signal mirrored

var _icon: ValidityIcon
var _hint: Label
var _mirror: Button
var _confirm: Button
var _cancel: Button
var _buttons: HBoxContainer


func _ready() -> void:
	theme_type_variation = "CardPanel"
	var column := UIKit.vbox(8)
	add_child(column)
	var row := UIKit.hbox(10)
	column.add_child(row)
	_buttons = UIKit.hbox(10)
	column.add_child(_buttons)
	_icon = ValidityIcon.new()
	_icon.custom_minimum_size = Vector2(40, 40)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	_hint = UIKit.label("", "", true)
	row.add_child(_hint)
	_mirror = UIKit.icon_button("mirror", UIKit.t("build.mirror"), mirrored.emit)
	_buttons.add_child(_mirror)
	_cancel = UIKit.button(UIKit.t("ui.cancel"), _on_cancel)
	_buttons.add_child(_cancel)
	_confirm = UIKit.primary_button(UIKit.t("build.confirm"), _on_confirm)
	_buttons.add_child(_confirm)
	for button: Button in [_cancel, _confirm]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_valid(false)


func set_valid(valid: bool, hint: String = "", confirm_key: String = "build.confirm", cancel_key: String = "ui.cancel") -> void:
	_cancel.text = UIKit.t(cancel_key)
	_confirm.text = UIKit.t(confirm_key)
	_icon.valid = valid
	_hint.text = hint if hint != "" else UIKit.t("build.valid" if valid else "build.invalid")
	_confirm.disabled = not valid


func show_confirm(available: bool) -> void:
	_confirm.visible = available


func show_mirror(available: bool) -> void:
	_mirror.visible = available


func _on_cancel() -> void:
	cancelled.emit()


func _on_confirm() -> void:
	confirmed.emit()


class ValidityIcon extends Control:
	var valid: bool = false:
		set(value):
			valid = value
			queue_redraw()

	func _draw() -> void:
		var ink := ThemeFactory.INK
		draw_circle(size / 2.0, size.x / 2.0, ThemeFactory.LAVENDER if valid else ThemeFactory.SAND_DARK)
		if valid:
			draw_polyline(PackedVector2Array([size * Vector2(0.25, 0.52), size * Vector2(0.43, 0.7), size * Vector2(0.76, 0.32)]), ink, 4.0, true)
		else:
			draw_line(size * 0.3, size * 0.7, ink, 4.0, true)
			draw_line(size * Vector2(0.7, 0.3), size * Vector2(0.3, 0.7), ink, 4.0, true)
