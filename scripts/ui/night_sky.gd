class_name NightSky
extends Control

const SKY := Color("382B73")
const HILL := Color("2D2260")
const STAR := Color("F3E9FF")
const STAR_COUNT := 46
const STAR_SEED := 7
const HILL_STEPS := 32


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SKY)
	var random := RandomNumberGenerator.new()
	random.seed = STAR_SEED
	for _index in STAR_COUNT:
		var spot := Vector2(random.randf(), random.randf() * 0.8) * size
		draw_circle(spot, random.randf_range(1.0, 3.0), Color(STAR, random.randf_range(0.2, 0.7)), true, -1.0, true)
	var hill := PackedVector2Array()
	for step in HILL_STEPS + 1:
		var along := float(step) / HILL_STEPS
		hill.append(Vector2(along * size.x, size.y * (0.88 + 0.03 * sin(along * TAU + 0.6))))
	hill.append_array([size, Vector2(0.0, size.y)])
	draw_colored_polygon(hill, HILL)
