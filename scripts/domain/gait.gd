class_name Gait
extends RefCounted

const RAMP_SECONDS := 0.6
const CRAWL := 0.15


## Next velocity on the way to a point: speeds up, bends towards it and slows down before a stop.
static func velocity(current: Vector2, to_target: Vector2, top_speed: float, stops: bool, delta: float) -> Vector2:
	var push := top_speed / RAMP_SECONDS
	var speed := top_speed
	if stops:
		speed = clampf(sqrt(2.0 * push * to_target.length()), top_speed * CRAWL, top_speed)
	return current.move_toward(to_target.normalized() * speed, push * 1.5 * delta)


static func slow_down(current: Vector2, top_speed: float, delta: float) -> Vector2:
	return current.move_toward(Vector2.ZERO, top_speed / RAMP_SECONDS * 2.0 * delta)
