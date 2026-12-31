class_name TileLandscape
extends Control

const HILL_STEPS := 24
const CORNER_STEPS := 8
const HILL_COLORS := {
	"Day": [Color("F28A2E"), Color("D96A1D")],
	"Night": [Color("4D3D95"), Color("382B73")],
	"Calm": [Color("196457"), Color("124A40")],
}
const HILL_HEIGHTS := {"Day": [0.66, 0.79], "Night": [0.66, 0.79], "Calm": [0.5, 0.67]}
const SUN := Color("FFE08A")
const MOON := Color("F3E9FF")
const STARS: Array[Vector2] = [Vector2(0.1, 0.58), Vector2(0.3, 0.55), Vector2(0.36, 0.42), Vector2(0.62, 0.38)]

var _tone: String


func _init(tone: String) -> void:
	_tone = tone
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if minf(size.x, size.y) < ThemeFactory.TILE_RADIUS * 4.0:
		return
	if _tone == "Night":
		_draw_moon()
	elif _tone == "Day":
		draw_circle(Vector2(size.x * 0.8, size.y * 0.42), 36.0, SUN, true, -1.0, true)
	_draw_hill(HILL_COLORS[_tone][0], HILL_HEIGHTS[_tone][0], 0.07, 0.6)
	_draw_hill(HILL_COLORS[_tone][1], HILL_HEIGHTS[_tone][1], 0.04, 3.4)


func _draw_moon() -> void:
	var center := Vector2(size.x * 0.48, size.y * 0.5)
	draw_circle(center, 24.0, MOON, true, -1.0, true)
	draw_circle(center + Vector2(12, -7), 21.0, ThemeFactory.VIOLET, true, -1.0, true)
	for star in STARS:
		draw_circle(star * size, 3.0, MOON, true, -1.0, true)


func _draw_hill(color: Color, height: float, swing: float, phase: float) -> void:
	var outline := PackedVector2Array()
	for step in HILL_STEPS + 1:
		var along := float(step) / HILL_STEPS
		outline.append(Vector2(along * size.x, size.y * (height + swing * sin(along * TAU * 0.8 + phase))))
	outline.append_array(_corner(Vector2(size.x, size.y), 0.0))
	outline.append_array(_corner(Vector2(0, size.y), PI / 2.0))
	draw_colored_polygon(outline, color)
	outline.append(outline[0])
	draw_polyline(outline, color, 2.0, true)


func _corner(corner: Vector2, from_angle: float) -> PackedVector2Array:
	var radius := float(ThemeFactory.TILE_RADIUS)
	var center := Vector2(clampf(corner.x, radius, size.x - radius), corner.y - radius)
	var points := PackedVector2Array()
	for step in CORNER_STEPS + 1:
		points.append(center + Vector2.from_angle(from_angle + PI / 2.0 * step / CORNER_STEPS) * (radius - 1.0))
	return points
