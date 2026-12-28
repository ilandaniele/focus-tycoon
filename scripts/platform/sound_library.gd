class_name SoundLibrary
extends RefCounted

const AMBIENT_IDS: Array[String] = ["rain", "forest", "brown", "cafe", "library", "ocean", "stream", "fireplace", "thunder", "wind", "night", "train", "white"]
const PREMIUM_AMBIENT_IDS: Array[String] = ["ocean", "stream", "fireplace", "thunder", "wind", "night", "train", "white"]
const SFX_IDS: Array[String] = ["bell", "pop", "cue_inhale", "cue_exhale", "cue_hold", "coin", "fanfare"]
const PHASE_CUES := {"inhale": "cue_inhale", "exhale": "cue_exhale", "hold": "cue_hold", "retain": "cue_hold"}
const AMBIENT_PATH := "res://assets/audio/ambient/%s.ogg"
const SFX_PATH := "res://assets/audio/sfx/%s.ogg"


static func is_ambient_locked(id: String, has_premium: bool) -> bool:
	return id in PREMIUM_AMBIENT_IDS and not has_premium


static func playable_ambient(id: String, has_premium: bool) -> String:
	return "none" if is_ambient_locked(id, has_premium) else id


static func cue_for(phase_name: String) -> String:
	return PHASE_CUES.get(phase_name, "")


static func ambient(id: String) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load(AMBIENT_PATH % id)
	stream.loop = true
	return stream


static func sfx(id: String) -> AudioStreamOggVorbis:
	return load(SFX_PATH % id)
