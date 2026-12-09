extends TestCase


func test_every_sfx_renders_audible_16_bit_audio() -> void:
	for id in AudioSynth.SFX_IDS:
		var stream := AudioSynth.sfx(id)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, id)
		assert_true(stream.data.size() > 0, id)
		assert_true(_peak(stream.data) > 1000, id + " is silent")


func test_pop_is_shorter_than_bell() -> void:
	assert_true(AudioSynth.sfx("pop").data.size() < AudioSynth.sfx("bell").data.size())


func test_every_ambient_is_audible_finite_and_unclipped() -> void:
	for id in AudioSynth.AMBIENT_IDS:
		var synth := AudioSynth.new()
		var buffer := synth.fill(synth.sampler_for(id), AudioSynth.MIX_RATE * 4)
		var peak := 0.0
		for frame in buffer:
			assert_true(is_finite(frame.x), id + " is not finite")
			peak = maxf(peak, absf(frame.x))
		assert_true(peak > 0.02, id + " is silent")
		assert_true(peak <= 1.0, id + " clips")


func test_original_ambients_stay_free() -> void:
	for id in ["rain", "forest", "brown", "cafe", "library"]:
		assert_true(id in AudioSynth.AMBIENT_IDS, id)
		assert_false(id in AudioSynth.PREMIUM_AMBIENT_IDS, id)


func test_premium_ambients_are_known_ambients() -> void:
	assert_eq(AudioSynth.PREMIUM_AMBIENT_IDS.size(), 8)
	for id in AudioSynth.PREMIUM_AMBIENT_IDS:
		assert_true(id in AudioSynth.AMBIENT_IDS, id)


func test_premium_ambients_are_locked_without_premium() -> void:
	assert_true(AudioSynth.is_ambient_locked("ocean", false))
	assert_false(AudioSynth.is_ambient_locked("ocean", true))
	assert_false(AudioSynth.is_ambient_locked("rain", false))
	assert_false(AudioSynth.is_ambient_locked("none", false))


func test_locked_ambient_falls_back_to_none() -> void:
	assert_eq(AudioSynth.playable_ambient("train", false), "none")
	assert_eq(AudioSynth.playable_ambient("train", true), "train")
	assert_eq(AudioSynth.playable_ambient("cafe", false), "cafe")


func test_ambient_samplers_differ() -> void:
	var synth := AudioSynth.new()
	var seen: Dictionary = {}
	for id in AudioSynth.AMBIENT_IDS:
		seen[synth.sampler_for(id).get_method()] = true
	assert_eq(seen.size(), AudioSynth.AMBIENT_IDS.size())


func test_phase_cues_are_short_and_distinct() -> void:
	var renders: Dictionary = {}
	for id in ["cue_inhale", "cue_exhale", "cue_hold"]:
		assert_true(id in AudioSynth.SFX_IDS, id)
		var stream := AudioSynth.sfx(id)
		assert_true(stream.data.size() < AudioSynth.sfx("bell").data.size(), id)
		assert_true(_peak(stream.data) > 1000, id + " is silent")
		renders[hash(stream.data)] = true
	assert_eq(renders.size(), 3)
	assert_eq(AudioSynth.cue_for("inhale"), "cue_inhale")
	assert_eq(AudioSynth.cue_for("retain"), "cue_hold")
	assert_eq(AudioSynth.cue_for("rest"), "")


func _peak(data: PackedByteArray) -> int:
	var peak := 0
	for offset in range(0, data.size(), 2):
		peak = maxi(peak, absi(data.decode_s16(offset)))
	return peak
