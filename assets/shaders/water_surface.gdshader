shader_type spatial;
render_mode cull_disabled;

uniform float time_scale : hint_range(0.0, 3.0) = 1.0;
uniform vec4 shallow_color : source_color = vec4(0.12, 0.48, 0.58, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.18, 0.38, 1.0);
uniform vec4 river_color : source_color = vec4(0.10, 0.42, 0.55, 1.0);
uniform float is_river_channel : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec2 v_tile_meta;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_tile_meta = UV2;
}

void fragment() {
	float is_river = max(is_river_channel, v_tile_meta.y);
	vec3 base = mix(deep_color.rgb, shallow_color.rgb, 0.35);
	if (is_river > 0.5) {
		base = mix(base, river_color.rgb, 0.72);
	}

	float wave_a = sin(world_pos.x * 0.65 + TIME * 1.5 * time_scale) * 0.5 + 0.5;
	float wave_b = sin(world_pos.z * 0.52 - TIME * 1.2 * time_scale) * 0.5 + 0.5;
	float ripple = (wave_a * wave_b) * 0.08;
	float sparkle = noise2d(world_pos.xz * 0.35 + vec2(TIME * 0.15 * time_scale)) * 0.04;

	vec3 water = base + vec3(ripple + sparkle);
	ALBEDO = water;
	ROUGHNESS = 0.08;
	METALLIC = 0.02;
	SPECULAR = 0.65;
}
