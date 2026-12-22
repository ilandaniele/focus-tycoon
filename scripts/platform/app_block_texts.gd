class_name AppBlockTexts
extends RefCounted


static func shield() -> Dictionary:
	return _pick({
		"title": "app_block.shield_title", "body": "app_block.shield_body", "remaining": "app_block.shield_remaining",
		"button": "app_block.shield_button", "close": "app_block.shield_close", "notification": "app_block.notification", "channel": "app_block.channel",
	})


static func picker() -> Dictionary:
	return _pick({"title": "app_block.picker_title", "done": "app_block.picker_done", "cancel": "app_block.picker_cancel"})


static func usage() -> Dictionary:
	return _pick({
		"title": "app_block.usage_title", "line": "app_block.usage_line",
		"empty": "app_block.usage_empty", "close": "app_block.usage_close",
	})


static func _pick(keys: Dictionary) -> Dictionary:
	var texts := {}
	for field: String in keys:
		texts[field] = TranslationServer.translate(keys[field])
	return texts
