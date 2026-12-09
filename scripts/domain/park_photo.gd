class_name ParkPhoto
extends RefCounted

const PREFIX := "focus-tycoon"


static func file_name(unix: int, tz_offset: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(unix + tz_offset)
	return "%s-%04d%02d%02d-%02d%02d%02d.png" % [PREFIX, t.year, t.month, t.day, t.hour, t.minute, t.second]
