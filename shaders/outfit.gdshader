shader_type canvas_item;

varying vec3 outfit;

void vertex() {
	outfit = COLOR.rgb;
	COLOR.rgb = vec3(1.0);
}

void fragment() {
	float light = max(COLOR.r, COLOR.b);
	float cloth = clamp((min(COLOR.r, COLOR.b) - COLOR.g) / max(light, 0.01) * 1.5, 0.0, 1.0);
	COLOR.rgb = mix(COLOR.rgb, outfit * light, cloth);
}
