class_name RewardWallet
extends HBoxContainer

const RESOURCES: Array[String] = ["coins", "nature"]

var _pills: Dictionary = {}


func _init(pending: Dictionary) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	for resource in RESOURCES:
		var pill := UIKit.resource_pill(resource, Economy.balance(resource) - int(pending.get(resource, 0)))
		pill.theme_type_variation = "WalletPill"
		pill.set_meta("value", Economy.balance(resource) - int(pending.get(resource, 0)))
		_pills[resource] = pill
		add_child(pill)


func receive(gains: Dictionary, from: Control) -> void:
	for resource: String in _pills:
		if int(gains.get(resource, 0)) <= 0:
			continue
		if UIKit.reduce_motion():
			_land(resource)
			continue
		var landed := Juice.fly(self, resource, int(gains[resource]), from.get_global_rect().get_center(), _pills[resource])
		get_tree().create_timer(landed).timeout.connect(_land.bind(resource))


func _land(resource: String) -> void:
	if not is_inside_tree():
		return
	AudioService.play_sfx("coin")
	UIKit.set_pill_value(_pills[resource], Economy.balance(resource))
