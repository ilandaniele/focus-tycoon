extends TestCase


const MIX_RATE := 44100


func test_every_sfx_is_audible_and_unclipped() -> void:
	for id in SoundLibrary.SFX_IDS:
		_assert_audible(SoundLibrary.sfx(id), 1.0, id)


func test_pop_is_shorter_than_bell() -> void:
	assert_true(SoundLibrary.sfx("pop").get_length() < SoundLibrary.sfx("bell").get_length())


func test_every_ambient_is_audible_finite_and_unclipped() -> void:
	for id in SoundLibrary.AMBIENT_IDS:
		_assert_audible(SoundLibrary.ambient(id), 4.0, id)


func test_every_ambient_is_a_long_seamless_loop() -> void:
	for id in SoundLibrary.AMBIENT_IDS:
		var stream := SoundLibrary.ambient(id)
		assert_true(stream.loop, id)
		assert_true(stream.get_length() >= 45.0, id)


func test_original_ambients_stay_free() -> void:
	for id in ["rain", "forest", "brown", "cafe", "library"]:
		assert_true(id in SoundLibrary.AMBIENT_IDS, id)
		assert_false(id in SoundLibrary.PREMIUM_AMBIENT_IDS, id)


func test_premium_ambients_are_known_ambients() -> void:
	assert_eq(SoundLibrary.PREMIUM_AMBIENT_IDS.size(), 8)
	for id in SoundLibrary.PREMIUM_AMBIENT_IDS:
		assert_true(id in SoundLibrary.AMBIENT_IDS, id)


func test_premium_ambients_are_locked_without_premium() -> void:
	assert_true(SoundLibrary.is_ambient_locked("ocean", false))
	assert_false(SoundLibrary.is_ambient_locked("ocean", true))
	assert_false(SoundLibrary.is_ambient_locked("rain", false))
	assert_false(SoundLibrary.is_ambient_locked("none", false))


func test_locked_ambient_falls_back_to_none() -> void:
	assert_eq(SoundLibrary.playable_ambient("train", false), "none")
	assert_eq(SoundLibrary.playable_ambient("train", true), "train")
	assert_eq(SoundLibrary.playable_ambient("cafe", false), "cafe")


func test_ambients_are_different_recordings() -> void:
	var seen: Dictionary = {}
	for id in SoundLibrary.AMBIENT_IDS:
		seen[hash(_mix(SoundLibrary.ambient(id), 0.5))] = true
	assert_eq(seen.size(), SoundLibrary.AMBIENT_IDS.size())


func test_phase_cues_are_short_and_distinct() -> void:
	var renders: Dictionary = {}
	for id in ["cue_inhale", "cue_exhale", "cue_hold"]:
		assert_true(id in SoundLibrary.SFX_IDS, id)
		var stream := SoundLibrary.sfx(id)
		assert_true(stream.get_length() < SoundLibrary.sfx("bell").get_length(), id)
		renders[hash(_mix(stream, 1.0))] = true
	assert_eq(renders.size(), 3)
	assert_eq(SoundLibrary.cue_for("inhale"), "cue_inhale")
	assert_eq(SoundLibrary.cue_for("retain"), "cue_hold")
	assert_eq(SoundLibrary.cue_for("rest"), "")


func _assert_audible(stream: AudioStream, seconds: float, id: String) -> void:
	var peak := 0.0
	for frame in _mix(stream, seconds):
		assert_true(is_finite(frame.x) and is_finite(frame.y), id + " is not finite")
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	assert_true(peak > 0.02, id + " is silent")
	assert_true(peak <= 1.0, id + " clips")


func _mix(stream: AudioStream, seconds: float) -> PackedVector2Array:
	var playback := stream.instantiate_playback()
	playback.start()
	return playback.mix_audio(1.0, int(MIX_RATE * seconds))
