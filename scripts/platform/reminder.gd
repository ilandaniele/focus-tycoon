class_name Reminder
extends RefCounted

const ID := "daily_reminder"
const DAY_S := 86400
const LOWERCASE_NOUNS: Array[String] = ["es", "en", "fr"]


static func refresh() -> void:
	if not GameState.settings.get("reminders_enabled", false):
		Platform.cancel_notification(ID)
		return
	var local_s: int = GameState.now() + GameState.clock.tz_offset_seconds()
	var wait_s := posmod(int(GameState.settings.get("reminder_hour", 9)) * 3600 - local_s % DAY_S, DAY_S)
	Platform.schedule_notification(ID, maxi(wait_s, 60), UIKit.t("reminder.title"), body(), DAY_S)


## Spoken by one of the animals, a different one each day it is scheduled.
static func body() -> String:
	var animals: Array = GameState.park.animals.values()
	if animals.is_empty():
		return UIKit.t("reminder.body")
	var animal: Dictionary = animals[DayKey.seed_of(GameState.today()) % animals.size()]
	if animal.get("name", "") != "":
		return UIKit.fmt("reminder.named", [animal["name"]])
	var species := UIKit.t("species." + animal["species_id"])
	return UIKit.fmt("reminder.animal", [species.to_lower() if I18n.locale() in LOWERCASE_NOUNS else species])
