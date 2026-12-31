class_name BreathPattern
extends RefCounted

const IDLE_SWAY_S := 8.0

var _exercise: Dictionary
var _phases: Array


func _init(exercise: Dictionary) -> void:
	_exercise = exercise
	_phases = _expand(exercise.get("phases", []))


func at(elapsed_s: int) -> Dictionary:
	return _guided_phase(elapsed_s) if _phases.is_empty() else _breath_phase(elapsed_s)


static func lung_amount(step: Dictionary, elapsed: float, current: float) -> float:
	match step.get("name", ""):
		"inhale":
			return _smooth_progress(step, elapsed)
		"exhale":
			return 1.0 - _smooth_progress(step, elapsed)
		"hold", "retain":
			return current
	return 0.5 + 0.5 * sin(elapsed * TAU / IDLE_SWAY_S)


static func _smooth_progress(step: Dictionary, elapsed: float) -> float:
	return (float(step["elapsed"]) + elapsed - floorf(elapsed)) / float(step["seconds"])


func _expand(phases: Array) -> Array:
	var flat: Array = []
	for phase: Dictionary in phases:
		if phase.has("repeat"):
			for _round in int(phase["repeat"]):
				flat.append_array(_expand(phase["phases"]))
		else:
			flat.append(phase)
	return flat


func _breath_phase(elapsed_s: int) -> Dictionary:
	var cycle_s := 0
	for phase: Dictionary in _phases:
		cycle_s += int(phase["seconds"])
	var into_cycle: int = elapsed_s % cycle_s
	for index in _phases.size():
		var seconds: int = int(_phases[index]["seconds"])
		if into_cycle < seconds:
			return {"name": _phases[index]["name"], "index": index, "seconds": seconds, "elapsed": into_cycle, "progress": float(into_cycle) / seconds}
		into_cycle -= seconds
	return {}


func _guided_phase(elapsed_s: int) -> Dictionary:
	var prompts: Array = _exercise["prompts"]
	var every_s: int = int(_exercise["prompt_every_s"])
	@warning_ignore("integer_division")
	var index: int = (elapsed_s / every_s) % prompts.size()
	var into_prompt: int = elapsed_s % every_s
	return {"name": "prompt", "prompt": prompts[index], "index": index, "seconds": every_s, "elapsed": into_prompt, "progress": float(into_prompt) / every_s}
