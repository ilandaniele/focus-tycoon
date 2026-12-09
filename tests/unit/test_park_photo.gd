extends TestCase

const DIR := "user://test_park_photo/"


func after_each() -> void:
	for file_name in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file_name))


func test_file_name_uses_local_time() -> void:
	assert_eq(ParkPhoto.file_name(0, 0), "focus-tycoon-19700101-000000.png")
	assert_eq(ParkPhoto.file_name(0, 3 * 3600 + 61), "focus-tycoon-19700101-030101.png")


func test_save_writes_png_in_folder() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	var result := PhotoSaver.save_to_folder(image, DIR, "photo.png")
	assert_true(result["ok"])
	assert_true(FileAccess.file_exists(DIR.path_join("photo.png")))


func test_save_without_image_fails() -> void:
	var result := PhotoSaver.save_to_folder(null, DIR, "photo.png")
	assert_false(result["ok"])
	assert_eq(result["error"], "photo_failed")
