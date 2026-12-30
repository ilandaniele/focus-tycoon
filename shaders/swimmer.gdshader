shader_type canvas_item;

#include "res://shaders/frame_blend.gdshaderinc"

uniform float waterline = 9.0;
uniform float softness = 2.0;
uniform vec3 water_color : source_color = vec3(0.2, 0.58, 0.78);

varying float height;

void vertex() {
	tint = COLOR;
	height = -VERTEX.y;
	VERTEX.x *= turn;
}

void fragment() {
	COLOR = blended(TEXTURE, UV) * tint;
	float under = smoothstep(waterline + softness, waterline - softness, height);
	float depth = under * smoothstep(waterline, -waterline, height);
	COLOR.rgb = mix(COLOR.rgb, water_color, under * 0.3 + depth * 0.3);
	COLOR.a *= 1.0 - under * 0.1 - depth * 0.45;
}
