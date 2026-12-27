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
