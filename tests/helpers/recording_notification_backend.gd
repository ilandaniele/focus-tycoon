class_name RecordingNotificationBackend
extends NotificationBackend

var scheduled: Dictionary = {}
var titles: Array[String] = []


func schedule(id: String, in_seconds: int, title: String, _body: String, _repeat_seconds: int = 0) -> void:
	scheduled[id] = in_seconds
	titles.append(title)


func cancel(id: String) -> void:
	scheduled.erase(id)
