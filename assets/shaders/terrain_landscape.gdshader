shader_type spatial;
render_mode cull_disabled;

uniform float debug_overlay_strength : hint_range(0.0, 1.0) = 0.0;
uniform float time_scale : hint_range(0.0, 3.0) = 1.0;
uniform vec4 grass_tint : source_color = vec4(0.34, 0.58, 0.24, 1.0);
uniform vec4 forest_tint : source_color = vec4(0.16, 0.42, 0.14, 1.0);
uniform vec4 farmland_tint : source_color = vec4(0.58, 0.48, 0.22, 1.0);
uniform vec4 rock_tint : source_color = vec4(0.52, 0.5, 0.46, 1.0);
uniform vec4 water_tint : source_color = vec4(0.08, 0.34, 0.62, 1.0);
uniform vec4 river_tint : source_color = vec4(0.1, 0.48, 0.78, 1.0);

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

vec3 terrain_albedo(vec2 tile_meta, vec3 position) {
	float type_norm = tile_meta.x;
	float is_river = tile_meta.y;
	int tile_type = int(floor(type_norm * 8.0 + 0.001));
	vec2 uv = position.xz * 0.18;
	float macro = noise2d(uv * 0.35);
	float detail = noise2d(uv * 2.4);

	if (tile_type == 4) {
		return mix(water_tint.rgb, water_tint.rgb * 0.85, detail * 0.25);
	}
	if (is_river > 0.5) {
		float ripple = sin(position.x * 0.7 + TIME * 1.4 * time_scale) * 0.04;
		ripple += sin(position.z * 0.55 - TIME * 1.1 * time_scale) * 0.04;
		return river_tint.rgb + vec3(ripple);
	}
	if (tile_type == 3) {
		vec3 rock = mix(rock_tint.rgb, rock_tint.rgb * 1.08, macro);
		return rock + vec3(detail * 0.08);
	}
	if (tile_type == 2) {
		vec3 forest = mix(forest_tint.rgb, forest_tint.rgb * 0.92, detail);
		return forest + vec3(macro * 0.06);
	}
	if (tile_type == 5) {
		vec3 farm = mix(farmland_tint.rgb, farmland_tint.rgb * 1.05, detail);
		return farm + vec3(macro * 0.04);
	}

	vec3 grass = mix(grass_tint.rgb, grass_tint.rgb * 1.06, macro);
	grass += vec3(detail * 0.05, detail * 0.03, detail * 0.01);
	return grass;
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

	float type_norm = v_tile_meta.x;
	int tile_type = int(floor(type_norm * 8.0 + 0.001));
	if (tile_type == 4 || v_tile_meta.y > 0.5) {
		float wave = sin(world_pos.x * 0.8 + TIME * 1.6 * time_scale) * 0.5 + 0.5;
		wave *= sin(world_pos.z * 0.65 - TIME * 1.2 * time_scale) * 0.5 + 0.5;
		ALBEDO += vec3(wave * 0.04);
		ROUGHNESS = 0.08;
		METALLIC = 0.05;
		SPECULAR = 0.65;
	} else if (tile_type == 3) {
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		ROUGHNESS = 0.96;
		METALLIC = 0.0;
	}
}
