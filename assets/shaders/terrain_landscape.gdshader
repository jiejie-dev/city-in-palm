shader_type spatial;
render_mode cull_disabled;

uniform float debug_overlay_strength : hint_range(0.0, 1.0) = 0.0;
uniform float time_scale : hint_range(0.0, 3.0) = 1.0;
uniform float cell_size = 10.0;
uniform vec4 grass_tint : source_color = vec4(0.28, 0.46, 0.24, 1.0);
uniform vec4 forest_tint : source_color = vec4(0.14, 0.34, 0.16, 1.0);
uniform vec4 farmland_tint : source_color = vec4(0.48, 0.42, 0.22, 1.0);
uniform vec4 rock_tint : source_color = vec4(0.46, 0.44, 0.42, 1.0);
uniform vec4 water_tint : source_color = vec4(0.06, 0.28, 0.52, 1.0);
uniform vec4 river_tint : source_color = vec4(0.08, 0.38, 0.62, 1.0);

varying vec3 world_pos;
varying vec4 v_color;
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

vec3 tint_for_tile_type(int tile_type) {
	if (tile_type == 4) {
		return water_tint.rgb;
	}
	if (tile_type == 3) {
		return rock_tint.rgb;
	}
	if (tile_type == 2) {
		return forest_tint.rgb;
	}
	if (tile_type == 5) {
		return farmland_tint.rgb;
	}
	return grass_tint.rgb;
}

float tile_edge_blend(vec3 position) {
	vec2 frac_tile = fract(position.xz / cell_size);
	vec2 edge = min(frac_tile, 1.0 - frac_tile);
	return smoothstep(0.0, 0.22, min(edge.x, edge.y));
}

vec3 terrain_albedo(vec2 tile_meta, vec3 position) {
	float is_river = tile_meta.y;
	int tile_type = int(floor(tile_meta.x * 8.0 + 0.001));
	vec2 world_uv = position.xz * 0.07;
	float macro = noise2d(world_uv * 0.55);
	float detail = noise2d(world_uv * 3.6);
	float micro = noise2d(world_uv * 11.0);
	float edge_blend = tile_edge_blend(position);

	vec3 base = tint_for_tile_type(tile_type);
	vec3 world_variation = vec3(
		macro * 0.08 + detail * 0.04,
		macro * 0.05 + micro * 0.025,
		detail * 0.03
	);
	base = mix(base, base * (0.92 + macro * 0.12), 0.65) + world_variation;
	base = mix(base, base * (0.96 + detail * 0.08), edge_blend);

	if (tile_type == 4) {
		return mix(base, base * 0.88, detail * 0.25);
	}
	if (is_river > 0.5) {
		float ripple = sin(position.x * 0.7 + TIME * 1.4 * time_scale) * 0.035;
		ripple += sin(position.z * 0.55 - TIME * 1.1 * time_scale) * 0.035;
		return mix(river_tint.rgb, base, 0.25) + vec3(ripple);
	}
	if (tile_type == 2) {
		base += vec3(0.0, detail * 0.05, 0.0);
	}
	return base;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR;
	v_tile_meta = UV2;
}

void fragment() {
	vec3 base = terrain_albedo(v_tile_meta, world_pos);
	vec3 debug_color = v_color.rgb;
	ALBEDO = mix(base, debug_color, debug_overlay_strength);

	int tile_type = int(floor(v_tile_meta.x * 8.0 + 0.001));
	if (tile_type == 4 || v_tile_meta.y > 0.5) {
		float wave = sin(world_pos.x * 0.8 + TIME * 1.6 * time_scale) * 0.5 + 0.5;
		wave *= sin(world_pos.z * 0.65 - TIME * 1.2 * time_scale) * 0.5 + 0.5;
		ALBEDO += vec3(wave * 0.035);
		ROUGHNESS = 0.1;
		METALLIC = 0.04;
		SPECULAR = 0.55;
	} else if (tile_type == 3) {
		ROUGHNESS = 0.9;
		METALLIC = 0.0;
		NORMAL = normalize(mix(NORMAL, normalize(NORMAL + vec3(0.0, 0.18, 0.0)), 0.35));
	} else {
		ROUGHNESS = 0.94;
		METALLIC = 0.0;
	}
}
