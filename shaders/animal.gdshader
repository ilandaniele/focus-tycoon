shader_type canvas_item;

#include "res://shaders/frame_blend.gdshaderinc"

void vertex() {
	tint = COLOR;
	VERTEX.x *= turn;
}

void fragment() {
	COLOR = blended(TEXTURE, UV) * tint;
}
