shader_type canvas_item;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void fragment() {
	COLOR.rgb = vec3(dot(COLOR.rgb, LUMA));
}
