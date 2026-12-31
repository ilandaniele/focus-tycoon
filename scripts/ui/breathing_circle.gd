class_name BreathingCircle
extends Control

const MIN_SCALE := 0.45
const MIN_ALPHA := 0.35
const TRACK := Color("4D3D95")
const GLOW_RINGS := 3
const GLOW_REACH := 0.12
const GLOW_ALPHA := 0.16

var _amount: float = 0.0


func follow(step: Dictionary, elapsed: float) -> void:
	_amount = clampf(BreathPattern.lung_amount(step, elapsed, _amount), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var max_radius := minf(size.x, size.y) / 2.0
	var center := size / 2.0
	var color := ThemeFactory.LAVENDER
	draw_circle(center, max_radius, TRACK, true, -1.0, true)
	if UIKit.reduce_motion():
		draw_circle(center, max_radius * 0.8, Color(color, lerpf(MIN_ALPHA, 1.0, _amount)), true, -1.0, true)
		return
	var radius := max_radius * lerpf(MIN_SCALE, 1.0 - GLOW_REACH, _amount)
	for ring in range(GLOW_RINGS, 0, -1):
		draw_circle(center, radius + max_radius * GLOW_REACH * ring / GLOW_RINGS, Color(color, GLOW_ALPHA), true, -1.0, true)
	draw_circle(center, radius, color, true, -1.0, true)
