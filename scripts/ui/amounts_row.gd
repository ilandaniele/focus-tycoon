class_name AmountsRow
extends HBoxContainer

var _tone: String


func _init(tone: String) -> void:
	_tone = tone
	add_theme_constant_override("separation", 8)


func show_amounts(title: String, amounts: Dictionary, format: String) -> void:
	UIKit.clear(self)
	add_child(UIKit.label(title, _tone + "Label"))
	for resource: String in ["coins", "nature"]:
		if int(amounts.get(resource, 0)) > 0:
			var pill := UIKit.resource_pill(resource, 0)
			(pill.find_child("Value", true, false) as Label).text = format % int(amounts[resource])
			add_child(pill)
