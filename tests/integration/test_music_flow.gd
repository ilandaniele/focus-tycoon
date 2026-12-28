extends TestCase


func after_each() -> void:
	AudioService.stop_ambient()
	GameState.settings["vol_music"] = 0.7


func test_music_plays_in_the_park_and_stops_during_a_session() -> void:
	AudioService.stop_ambient()
	assert_true(AudioService.wants_music())
	AudioService.play_ambient("none")
	assert_false(AudioService.wants_music())
	AudioService.stop_ambient()
	assert_true(AudioService.wants_music())


func test_music_at_zero_volume_does_not_play() -> void:
	GameState.settings["vol_music"] = 0.0
	assert_false(AudioService.wants_music())


func test_sound_preview_ends_with_the_screen() -> void:
	AudioService.stop_ambient()
	AudioService.preview_ambient("rain")
	assert_false(AudioService.wants_music())
	AudioService.end_preview()
	assert_true(AudioService.wants_music())


func test_sound_preview_never_stops_a_running_session() -> void:
	AudioService.play_ambient("rain")
	AudioService.preview_ambient("forest")
	AudioService.end_preview()
	assert_false(AudioService.wants_music())
