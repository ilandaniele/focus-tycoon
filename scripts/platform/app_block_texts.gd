class_name AppBlockTexts
extends RefCounted


static func shield() -> Dictionary:
	return _pick({
		"title": "app_block.shield_title", "body": "app_block.shield_body", "remaining": "app_block.shield_remaining",
		"button": "app_block.shield_button", "close": "app_block.shield_close", "notification": "app_block.notification", "channel": "app_block.channel",
		"limit_title": "app_block.limit_title", "limit_body": "app_block.limit_body", "limit_status": "app_block.limit_status",
		"limit_extend": "app_block.limit_extend", "limit_warning": "app_block.limit_warning",
		"pass": "app_block.pass", "alert_title": "app_block.alert_title", "alert_body": "app_block.alert_body",
		"alert_channel": "app_block.alert_channel",
		"remind_title": "app_block.remind_title", "remind_body": "app_block.remind_body", "remind_notification": "app_block.remind_notification",
	})


static func guard(kind: String) -> Dictionary:
	return _pick({
		"running": "away.running_" + kind, "resting": "away.resting", "channel": "away.channel", "alert_channel": "away.alert_channel",
		"paused": "away.paused_title", "paused_body": "away.paused_body",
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
