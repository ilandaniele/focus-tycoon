class_name PhotoSaver
extends RefCounted

const FALLBACK_FOLDER := "user://photos/"


static func save(image: Image, file_name: String) -> Dictionary:
	if OS.has_feature("web"):
		return _download(image, file_name)
	var result := save_to_folder(image, _pictures_folder(), file_name)
	if not result["ok"] and image != null:
		result = save_to_folder(image, FALLBACK_FOLDER, file_name)
	return result


static func save_to_folder(image: Image, folder: String, file_name: String) -> Dictionary:
	if image == null or image.is_empty():
		return _fail()
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join(file_name)
	if image.save_png(path) != OK:
		return _fail()
	return {"ok": true, "error": "", "path": ProjectSettings.globalize_path(path)}


static func _download(image: Image, file_name: String) -> Dictionary:
	if image == null or image.is_empty():
		return _fail()
	JavaScriptBridge.download_buffer(image.save_png_to_buffer(), file_name, "image/png")
	return {"ok": true, "error": "", "path": ""}


static func _pictures_folder() -> String:
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return FALLBACK_FOLDER if folder == "" else folder.path_join("Focus Tycoon")


static func _fail() -> Dictionary:
	return {"ok": false, "error": "photo_failed", "path": ""}
