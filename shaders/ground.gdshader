shader_type canvas_item;

const float GRASS = 0.0;
const float PLANKS = 3.0;
const float COBBLE = 2.0;
const float STEPPING = 4.0;
const float MEADOW = 9.0;
const float SAVANNA = 10.0;
const float WATER = 11.0;
const vec2 HALF_TILE = vec2(64.0, 32.0);

uniform sampler2DArray layers : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform sampler2D coverage : filter_linear, repeat_disable;
uniform sampler2D kinds : filter_nearest, repeat_disable;
uniform sampler2D zones : filter_linear, repeat_disable;
uniform vec2 origin;
uniform float map_size = 34.0;
uniform float soft_floors = 0.0;

varying vec2 world;
varying vec2 cell;

void vertex() {
	world = VERTEX;
	vec2 steps = (VERTEX - origin) / HALF_TILE;
	cell = vec2(steps.x + steps.y, steps.y - steps.x) * 0.5 + 0.5;
}

vec3 water(vec2 at, float shore) {
	float slow = texture(variation, at * 0.23 + TIME * vec2(0.011, 0.007)).a;
	float fast = texture(variation, at * 0.31 - TIME * vec2(0.009, 0.013)).a;
	vec3 body = mix(vec3(0.42, 0.78, 0.86), vec3(0.16, 0.52, 0.73), smoothstep(0.5, 0.95, shore));
	return body + vec3(0.42, 0.42, 0.36) * slow * fast + vec3(0.05) * fast;
}

vec3 stream(vec3 land, vec2 at) {
	vec2 bend = texture(variation, at * 0.11).rg - 0.5;
	vec2 ripple = texture(variation, at * 0.83).gb - 0.5;
	float depth = texture(coverage, (at + bend * 0.7 + ripple * 0.22) / map_size).a;
	float lapping = 0.012 * sin(TIME * 1.3 + (at.x - at.y) * 2.4);
	vec3 stones = texture(layers, vec3(at * 0.9, COBBLE)).rgb;
	float bank = smoothstep(0.2, 0.3, depth + ripple.x * 0.16);
	vec3 shore = mix(land * mix(1.0, 0.78, smoothstep(0.08, 0.24, depth)), stones * vec3(0.98, 0.95, 0.9), bank);
	shore *= mix(1.0, 0.66, smoothstep(0.34, 0.44, depth));
	float wet = smoothstep(0.42, 0.46, depth + lapping);
	vec3 body = water(at, smoothstep(0.44, 0.95, depth));
	body = mix(vec3(dot(body, vec3(0.3, 0.6, 0.1))), body, 0.68) * vec3(0.98, 0.97, 0.93);
	float foam = wet * (1.0 - smoothstep(0.47, 0.54, depth + lapping + ripple.y * 0.06));
	return mix(shore, body + foam * 0.2, wet);
}

void fragment() {
	vec4 macro = texture(variation, cell * 0.06);
	vec4 detail = texture(variation, cell * 0.37);
	vec4 cover = texture(coverage, cell / map_size);
	vec2 kind = floor(texture(kinds, cell / map_size).rg * 255.0 + 0.5);
	vec3 blades = texture(layers, vec3(world / 256.0, GRASS)).rgb;
	float blade = (blades.g - 0.72) * 1.6;

	vec3 turf = blades * mix(vec3(0.95, 0.99, 0.98), vec3(1.13, 1.05, 0.9), smoothstep(0.3, 0.7, macro.r));
	turf *= 0.95 + 0.12 * detail.r;
	float wild = smoothstep(0.4, 0.62, cover.r + (detail.g - 0.5) * 0.5 + blade * 0.4);
	turf = mix(turf, turf * vec3(0.7, 0.83, 0.76), wild);

	vec4 zone = texture(zones, cell / map_size);
	float zoned = smoothstep(0.12, 0.5, zone.a + (detail.g - 0.5) * 0.35 + blade * 0.25) * step(0.01, zone.a);
	float shade = clamp(dot(turf, vec3(0.3, 0.6, 0.1)) * 1.1 + 0.35, 0.0, 1.15);
	turf = mix(turf, zone.rgb / max(zone.a, 0.01) * shade, zoned * 0.85);

	float is_floor = step(0.5, kind.g);
	float material = mix(kind.r, kind.g, is_floor);
	vec4 ground = texture(layers, vec3(cell * 0.5, material < MEADOW ? material : GRASS));

	float rough = material == PLANKS ? 0.0 : (detail.b - 0.5) * 0.3 + (detail.g - 0.5) * 0.2 - blade * 0.35;
	float reach = cover.g + rough;
	float path = smoothstep(0.46, 0.54, reach);
	float stones = material == STEPPING ? 1.0 : 0.0;
	vec3 rim = turf * (1.0 - 0.3 * smoothstep(0.22, 0.5, reach) * (1.0 - stones));
	vec3 worn = ground.rgb * mix(0.72, 1.0, smoothstep(0.5, 0.72, reach + stones));
	COLOR = vec4(mix(rim, worn, path * ground.a), 1.0);

	if (is_floor > 0.5) {
		vec3 base = ground.rgb;
		float light = dot(blades, vec3(0.3, 0.6, 0.1));
		if (material == MEADOW) {
			base = turf * vec3(1.12, 1.07, 0.94);
		} else if (material == SAVANNA) {
			base = mix(vec3(light) * vec3(1.36, 1.12, 0.66), ground.rgb * vec3(1.45, 1.0, 0.9), 0.3 * macro.g);
		} else if (material == WATER) {
			base = water(cell, cover.b);
		}
		vec3 edged = base * mix(0.74, 1.0, smoothstep(0.5, 0.78, cover.b));
		vec3 blended = mix(turf, base, smoothstep(0.58, 0.82, cover.b + rough * 0.6));
		COLOR.rgb = mix(edged, blended, material == WATER ? 0.0 : soft_floors);
	}
	if (cover.a > 0.01) {
		COLOR.rgb = stream(COLOR.rgb, cell);
	}
}
