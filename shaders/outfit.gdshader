shader_type canvas_item;

#include "res://shaders/frame_blend.gdshaderinc"

void vertex() {
	tint = COLOR;
	VERTEX.x *= turn;
}

void fragment() {
	COLOR = blended(TEXTURE, UV);
	float light = max(COLOR.r, COLOR.b);
	float cloth = clamp((min(COLOR.r, COLOR.b) - COLOR.g) / max(light, 0.01) * 1.5, 0.0, 1.0);
	COLOR.rgb = mix(COLOR.rgb, tint.rgb * light, cloth);
	COLOR.a *= tint.a;
}
