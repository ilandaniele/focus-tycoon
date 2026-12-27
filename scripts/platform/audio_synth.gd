class_name AudioSynth
extends RefCounted

const MIX_RATE := 11025
const SFX_RATE := 22050
const AMBIENT_IDS: Array[String] = ["rain", "forest", "brown", "cafe", "library", "ocean", "stream", "fireplace", "thunder", "wind", "night", "train", "white"]
const PREMIUM_AMBIENT_IDS: Array[String] = ["ocean", "stream", "fireplace", "thunder", "wind", "night", "train", "white"]
const SFX_IDS: Array[String] = ["bell", "pop", "cue_inhale", "cue_exhale", "cue_hold", "coin", "fanfare"]
const COIN_NOTES: Array[float] = [987.77, 1318.51]
const FANFARE_NOTES: Array[float] = [523.25, 659.25, 783.99, 1046.5]
const COIN_STEP_S := 0.07
const FANFARE_STEP_S := 0.12
const CUE_FREQUENCIES := {"cue_inhale": 523.25, "cue_exhale": 392.0, "cue_hold": 440.0}
const PHASE_CUES := {"inhale": "cue_inhale", "exhale": "cue_exhale", "hold": "cue_hold", "retain": "cue_hold"}
const RAIL_GAPS_S: Array[float] = [0.14, 1.45]

var _rng := RandomNumberGenerator.new()
var _brown: float = 0.0
var _rain_lowpass: float = 0.0
var _pink: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _drop_env: float = 0.0
var _drop_phase: float = 0.0
var _drop_freq: float = 0.0
var _chirp_env: float = 0.0
var _chirp_phase: float = 0.0
var _chirp_freq: float = 0.0
var _chirp_notes_left: int = 0
var _chirp_gap: int = 0
var _murmur: float = 0.0
var _murmur_swell: float = 0.0
var _clink_env: float = 0.0
var _clink_phase: float = 0.0
var _clink_freq: float = 0.0
var _rustle_env: float = 0.0
var _rustle_lowpass: float = 0.0
var _ocean_phase: float = 0.0
var _ocean_rate: float = TAU / (MIX_RATE * 9.0)
var _ocean_lowpass: float = 0.0
var _stream_fast: float = 0.0
var _stream_slow: float = 0.0
var _stream_flutter: float = 0.0
var _bubble := Voice.new()
var _fire_bed: float = 0.0
var _fire_flicker: float = 0.0
var _crackle := Voice.new()
var _crackle_lowpass: float = 0.0
var _storm_rain: float = 0.0
var _thunder_wait: int = MIX_RATE * 6
var _thunder_target: float = 0.0
var _thunder_level: float = 0.0
var _thunder_roll: float = 0.0
var _thunder_lowpass: float = 0.0
var _thunder_body: float = 0.0
var _gust: float = 0.0
var _wind_lowpass: float = 0.0
var _wind_body: float = 0.0
var _night_air: float = 0.0
var _crickets: Array[Cricket] = [Cricket.new(4100.0, 0.8), Cricket.new(3500.0, 1.1)]
var _rail_lowpass: float = 0.0
var _rail_sway: float = 0.0
var _rail_wait: int = 0
var _rail_gap: int = 0
var _clack := Voice.new()
var _clack_lowpass: float = 0.0
var _thump := Voice.new()
var _soft_white: float = 0.0


class Voice:
	var _env: float = 0.0
	var _decay: float = 0.0
	var _phase: float = 0.0
	var _step: float = 0.0
	var _glide: float = 0.0

	func trigger(level: float, decay: float, frequency: float = 0.0, glide_hz_per_s: float = 0.0) -> void:
		_env = level
		_decay = decay
		_phase = 0.0
		_step = TAU * frequency / MIX_RATE
		_glide = TAU * glide_hz_per_s / (MIX_RATE * MIX_RATE)

	func active() -> bool:
		return _env >= 0.001

	func tone() -> float:
		if not active():
			return 0.0
		var sample := sin(_phase) * _env
		_phase += _step
		_step += _glide
		_env *= _decay
		return sample

	func burst(noise: float) -> float:
		var sample := noise * _env
		_env *= _decay
		return sample


class Cricket:
	const PULSES := 3
	const PULSE_LENGTH := 220
	const PULSE_ON := 140
	var _tick: int = 0
	var _period: int
	var _step: float
	var _phase: float = 0.0
	var _gate: float = 0.0

	func _init(frequency: float, period_s: float) -> void:
		_step = TAU * frequency / MIX_RATE
		_period = int(period_s * MIX_RATE)

	func next() -> float:
		_tick = (_tick + 1) % _period
		var singing := _tick < PULSES * PULSE_LENGTH and _tick % PULSE_LENGTH < PULSE_ON
		_gate += 0.06 * ((1.0 if singing else 0.0) - _gate)
		_phase = fmod(_phase + _step, TAU)
		return sin(_phase) * _gate


static func is_ambient_locked(id: String, has_premium: bool) -> bool:
	return id in PREMIUM_AMBIENT_IDS and not has_premium


static func playable_ambient(id: String, has_premium: bool) -> String:
	return "none" if is_ambient_locked(id, has_premium) else id


static func sfx(id: String) -> AudioStreamWAV:
	if id == "pop":
		return _render(0.18, _pop_sample)
	if id == "coin":
		return _render(0.45, _notes_sample.bind(COIN_NOTES, COIN_STEP_S))
	if id == "fanfare":
		return _render(1.2, _notes_sample.bind(FANFARE_NOTES, FANFARE_STEP_S))
	if CUE_FREQUENCIES.has(id):
		return _render(0.6, _cue_sample.bind(float(CUE_FREQUENCIES[id])))
	return _render(1.8, _bell_sample)


static func cue_for(phase_name: String) -> String:
	return PHASE_CUES.get(phase_name, "")


static func _cue_sample(time: float, frequency: float) -> float:
	var tone := sin(TAU * frequency * time) + 0.25 * sin(TAU * frequency * 2.0 * time)
	return tone * minf(1.0, time * 60.0) * exp(-time * 6.0) * 0.3


static func _notes_sample(time: float, notes: Array[float], step_s: float) -> float:
	var sample := 0.0
	for index in notes.size():
		var note_time := time - index * step_s
		if note_time > 0.0:
			sample += _cue_sample(note_time, notes[index])
	return sample * 0.7


static func _bell_sample(time: float) -> float:
	var tone := sin(TAU * 660.0 * time) + 0.45 * sin(TAU * 1822.0 * time) * exp(-time * 2.0) + 0.2 * sin(TAU * 3564.0 * time) * exp(-time * 4.0)
	return tone * minf(1.0, time * 300.0) * exp(-time * 2.6) * 0.45


static func _pop_sample(time: float) -> float:
	var phase := TAU * (880.0 * time - 1200.0 * time * time)
	return sin(phase) * minf(1.0, time * 400.0) * exp(-time * 25.0) * 0.4


static func _render(seconds: float, sample_at: Callable) -> AudioStreamWAV:
	var count := int(SFX_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for index in count:
		var sample: float = sample_at.call(float(index) / SFX_RATE)
		data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SFX_RATE
	stream.data = data
	return stream


func sampler_for(id: String) -> Callable:
	match id:
		"rain":
			return _rain_sample
		"forest":
			return _forest_sample
		"cafe":
			return _cafe_sample
		"library":
			return _library_sample
		"ocean":
			return _ocean_sample
		"stream":
			return _stream_sample
		"fireplace":
			return _fireplace_sample
		"thunder":
			return _thunder_sample
		"wind":
			return _wind_sample
		"night":
			return _night_sample
		"train":
			return _train_sample
		"white":
			return _soft_white_sample
	return _brown_sample


func fill(sampler: Callable, frames: int) -> PackedVector2Array:
	var buffer := PackedVector2Array()
	buffer.resize(frames)
	for index in frames:
		var sample: float = sampler.call()
		buffer[index] = Vector2(sample, sample)
	return buffer


func _white() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _brown_sample() -> float:
	_brown = (_brown + 0.02 * _white()) / 1.02
	return _brown * 1.8


func _rain_sample() -> float:
	_rain_lowpass += 0.35 * (_white() - _rain_lowpass)
	var sample := _rain_lowpass * 0.4
	if _drop_env < 0.001 and _rng.randf() < 14.0 / MIX_RATE:
		_drop_env = 1.0
		_drop_phase = 0.0
		_drop_freq = _rng.randf_range(900.0, 2600.0)
	if _drop_env >= 0.001:
		sample += sin(_drop_phase) * _drop_env * 0.22
		_drop_phase += TAU * _drop_freq / MIX_RATE
		_drop_env *= 0.992
	return sample


func _forest_sample() -> float:
	return _pink_noise() * 0.1 + _chirp_sample()


func _pink_noise() -> float:
	var white := _white()
	_pink[0] = 0.99886 * _pink[0] + white * 0.0555179
	_pink[1] = 0.99332 * _pink[1] + white * 0.0750759
	_pink[2] = 0.96900 * _pink[2] + white * 0.1538520
	_pink[3] = 0.86650 * _pink[3] + white * 0.3104856
	_pink[4] = 0.55000 * _pink[4] + white * 0.5329522
	_pink[5] = -0.7616 * _pink[5] - white * 0.0168980
	var total := _pink[0] + _pink[1] + _pink[2] + _pink[3] + _pink[4] + _pink[5] + _pink[6] + white * 0.5362
	_pink[6] = white * 0.115926
	return total * 0.2


func _chirp_sample() -> float:
	if _chirp_gap > 0:
		_chirp_gap -= 1
	elif _chirp_notes_left > 0:
		_chirp_notes_left -= 1
		_chirp_env = 1.0
		_chirp_phase = 0.0
		_chirp_freq = _rng.randf_range(2200.0, 3400.0)
		_chirp_gap = 1100
	elif _rng.randf() < 0.6 / MIX_RATE:
		_chirp_notes_left = _rng.randi_range(2, 4)
	if _chirp_env < 0.001:
		return 0.0
	var sample := sin(_chirp_phase) * _chirp_env * 0.18
	_chirp_phase += TAU * _chirp_freq / MIX_RATE
	_chirp_freq += 0.4
	_chirp_env *= 0.9985
	return sample


func _cafe_sample() -> float:
	_murmur += 0.08 * (_pink_noise() - _murmur)
	_murmur_swell += 0.00002 * (_rng.randf() - _murmur_swell)
	var sample := _murmur * (0.32 + 0.2 * _murmur_swell)
	if _clink_env < 0.001 and _rng.randf() < 0.25 / MIX_RATE:
		_clink_env = 1.0
		_clink_phase = 0.0
		_clink_freq = _rng.randf_range(2600.0, 3800.0)
	if _clink_env >= 0.001:
		sample += sin(_clink_phase) * _clink_env * 0.12
		_clink_phase += TAU * _clink_freq / MIX_RATE
		_clink_env *= 0.9993
	return sample


func _library_sample() -> float:
	var sample := _brown_sample() * 0.35
	if _rustle_env < 0.001 and _rng.randf() < 0.08 / MIX_RATE:
		_rustle_env = 1.0
	if _rustle_env >= 0.001:
		_rustle_lowpass += 0.5 * (_white() - _rustle_lowpass)
		sample += _rustle_lowpass * _rustle_env * 0.25
		_rustle_env *= 0.9996
	return sample


func _drift(state: float, seconds: float) -> float:
	var rate := 1.0 / (seconds * MIX_RATE)
	return state + rate * (_white() * sqrt(2.0 / rate) - state)


func _ocean_sample() -> float:
	_ocean_phase += _ocean_rate
	if _ocean_phase >= TAU:
		_ocean_phase -= TAU
		_ocean_rate = TAU / (MIX_RATE * _rng.randf_range(7.0, 11.0))
	var swell := 0.5 - 0.5 * cos(_ocean_phase)
	swell *= swell
	_ocean_lowpass += (0.03 + 0.25 * swell) * (_white() - _ocean_lowpass)
	return _ocean_lowpass * (0.25 + 0.7 * swell) + _brown_sample() * 0.2


func _stream_sample() -> float:
	var white := _white()
	_stream_fast += 0.45 * (white - _stream_fast)
	_stream_slow += 0.05 * (white - _stream_slow)
	_stream_flutter = _drift(_stream_flutter, 0.08)
	var sample := (_stream_fast - _stream_slow) * (0.4 + 0.25 * clampf(_stream_flutter, -1.0, 1.0))
	if not _bubble.active() and _rng.randf() < 4.0 / MIX_RATE:
		_bubble.trigger(0.07, 0.996, _rng.randf_range(350.0, 900.0), 9000.0)
	return sample + _bubble.tone()


func _fireplace_sample() -> float:
	_fire_flicker = _drift(_fire_flicker, 0.5)
	_fire_bed += 0.025 * (_white() - _fire_bed)
	if _rng.randf() < 7.0 / MIX_RATE:
		_crackle.trigger(_rng.randf_range(0.2, 0.7), _rng.randf_range(0.8, 0.93))
	elif _rng.randf() < 0.3 / MIX_RATE:
		_crackle.trigger(0.8, 0.97)
	_crackle_lowpass += 0.55 * (_crackle.burst(_white()) - _crackle_lowpass)
	return _fire_bed * (1.6 + 0.6 * clampf(_fire_flicker, -1.0, 1.0)) + _crackle_lowpass


func _thunder_sample() -> float:
	_storm_rain += 0.18 * (_white() - _storm_rain)
	_thunder_wait -= 1
	if _thunder_wait <= 0:
		_thunder_wait = int(_rng.randf_range(14.0, 35.0) * MIX_RATE)
		_thunder_target = _rng.randf_range(0.5, 1.0)
	_thunder_target *= 0.99997
	_thunder_level += 0.0005 * (_thunder_target - _thunder_level)
	_thunder_roll = _drift(_thunder_roll, 0.35)
	_thunder_lowpass += 0.015 * (_white() - _thunder_lowpass)
	_thunder_body += 0.04 * (_thunder_lowpass - _thunder_body)
	var rumble := _thunder_body * _thunder_level * (5.0 + 2.0 * clampf(_thunder_roll, -1.0, 1.0))
	return _storm_rain * 0.3 + rumble


func _wind_sample() -> float:
	_gust = _drift(_gust, 3.0)
	var strength := clampf(0.55 + 0.5 * _gust, 0.15, 1.0)
	_wind_lowpass += (0.01 + 0.05 * strength) * (_white() - _wind_lowpass)
	_wind_body += (0.02 + 0.08 * strength) * (_wind_lowpass - _wind_body)
	return _wind_body * strength * 2.4


func _night_sample() -> float:
	_night_air += 0.05 * (_pink_noise() - _night_air)
	return _night_air * 0.35 + _crickets[0].next() * 0.035 + _crickets[1].next() * 0.022


func _train_sample() -> float:
	_rail_sway += TAU * 0.3 / MIX_RATE
	if _rail_sway >= TAU:
		_rail_sway -= TAU
	_rail_lowpass += 0.02 * (_white() - _rail_lowpass)
	_rail_wait -= 1
	if _rail_wait <= 0:
		_rail_gap = (_rail_gap + 1) % RAIL_GAPS_S.size()
		_rail_wait = int(RAIL_GAPS_S[_rail_gap] * _rng.randf_range(0.95, 1.05) * MIX_RATE)
		_clack.trigger(0.5, 0.99)
		_thump.trigger(0.18, 0.998, 85.0)
	_clack_lowpass += 0.25 * (_clack.burst(_white()) - _clack_lowpass)
	return _rail_lowpass * (1.4 + 0.3 * sin(_rail_sway)) + _clack_lowpass + _thump.tone()


func _soft_white_sample() -> float:
	_soft_white += 0.6 * (_white() - _soft_white)
	return _soft_white * 0.3
