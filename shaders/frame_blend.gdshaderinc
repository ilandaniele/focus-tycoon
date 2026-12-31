uniform float frames = 1.0;
uniform float frame = 0.0;
uniform float next_mix : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D past_strip : filter_linear_mipmap;
uniform float past_frames = 1.0;
uniform float past_frame = 0.0;
uniform float past_mix : hint_range(0.0, 1.0) = 0.0;
uniform float turn = 1.0;

varying vec4 tint;

vec4 over(vec4 from, vec4 to, float amount) {
	float alpha = mix(from.a, to.a, amount);
	return vec4(mix(from.rgb * from.a, to.rgb * to.a, amount) / max(alpha, 0.001), alpha);
}

vec4 blended(sampler2D strip, vec2 uv) {
	float across = uv.x * frames - frame;
	vec4 pose = texture(strip, uv);
	if (next_mix > 0.0) {
		vec2 next = vec2((mod(frame + 1.0, frames) + across) / frames, uv.y);
		pose = over(pose, texture(strip, next), next_mix);
	}
	if (past_mix > 0.0) {
		pose = over(pose, texture(past_strip, vec2((past_frame + across) / past_frames, uv.y)), past_mix);
	}
	return pose;
}
