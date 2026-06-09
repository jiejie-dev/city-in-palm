shader_type spatial;
render_mode cull_disabled, unshaded;

uniform float debug_overlay_strength : hint_range(0.0, 1.0) = 0.0;
uniform float use_debug_tile_map : hint_range(0.0, 1.0) = 0.0;
uniform float cell_size = 10.0;
uniform vec2 grid_size = vec2(100.0, 100.0);
uniform float meters_per_tile : hint_range(1.0, 64.0) = 10.0;
uniform float macro_variation : hint_range(0.0, 0.35) = 0.08;
uniform float uv_distortion : hint_range(0.0, 0.6) = 0.18;
uniform float texture_strength : hint_range(0.0, 1.0) = 0.82;
uniform float brightness_boost : hint_range(0.0, 0.4) = 0.06;
uniform vec4 grass_base : source_color = vec4(0.30, 0.52, 0.24, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.22, 0.42, 0.18, 1.0);
uniform vec4 grass_light : source_color = vec4(0.38, 0.62, 0.30, 1.0);
uniform vec4 pad_base : source_color = vec4(0.74, 0.68, 0.52, 1.0);
uniform vec4 pad_light : source_color = vec4(0.86, 0.80, 0.62, 1.0);
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D debug_tile_map : source_color, filter_nearest;
uniform sampler2D land_cover_mask : source_color, filter_nearest;
uniform float use_grass_texture : hint_range(0.0, 1.0) = 0.0;
uniform float use_land_cover_mask : hint_range(0.0, 1.0) = 0.0;
uniform float pad_texture_strength : hint_range(0.0, 1.0) = 0.38;
uniform float pad_brightness_boost : hint_range(0.0, 0.4) = 0.14;

varying vec3 world_pos;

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

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * noise2d(p);
		p *= 2.03;
		amplitude *= 0.5;
	}
	return value;
}

vec2 rotate_xz(vec2 p, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// 世界坐标 → 重复 UV；尺度固定，缩放相机时贴图与建筑保持对齐
vec2 world_grass_uv(
	vec2 world_xz,
	float tile_meters,
	vec2 layer_seed,
	float distort_strength,
	float rot_angle
) {
	vec2 offset_xz = world_xz + layer_seed * 13.7;
	vec2 rotated = rotate_xz(offset_xz, rot_angle);
	vec2 base = rotated / tile_meters;
	vec2 warp = vec2(
		fbm(world_xz * 0.028 + layer_seed),
		fbm(world_xz * 0.028 + layer_seed + vec2(17.3, 9.1))
	);
	return base + (warp - 0.5) * distort_strength;
}

vec3 procedural_grass(vec2 world_xz) {
	vec2 macro_uv = world_xz * 0.012;
	float macro = fbm(macro_uv);
	vec3 color = mix(grass_dark.rgb, grass_base.rgb, macro);
	color = mix(color, grass_light.rgb, fbm(macro_uv * 1.7 + vec2(9.0, 4.0)) * 0.35);
	return color;
}

vec3 procedural_building_pad(vec2 world_xz) {
	vec2 macro_uv = world_xz * 0.016;
	float macro = fbm(macro_uv);
	float detail = fbm(macro_uv * 2.4 + vec2(6.0, 11.0));
	vec3 color = mix(pad_base.rgb, pad_light.rgb, macro);
	color += vec3(detail * 0.035);
	return color;
}

vec3 sample_grass_texture(vec2 world_xz, float tile_meters, float distort) {
	vec2 uv_a = world_grass_uv(world_xz, tile_meters, vec2(3.0, 7.0), distort, 0.31);
	vec2 uv_b = world_grass_uv(world_xz, tile_meters * 1.618, vec2(41.0, 13.0), distort * 0.92, 1.07);
	vec2 uv_c = world_grass_uv(world_xz, tile_meters * 2.317, vec2(89.0, 27.0), distort * 0.78, 2.19);
	vec2 uv_d = world_grass_uv(world_xz, tile_meters * 0.707, vec2(157.0, 53.0), distort * 0.68, 0.83);

	vec3 tex_a = texture(grass_albedo, uv_a).rgb;
	vec3 tex_b = texture(grass_albedo, uv_b).rgb;
	vec3 tex_c = texture(grass_albedo, uv_c).rgb;
	vec3 tex_d = texture(grass_albedo, uv_d).rgb;

	float blend_ab = fbm(world_xz * 0.038 + vec2(12.0, 4.0));
	float blend_cd = fbm(world_xz * 0.044 + vec2(33.0, 8.0));
	vec3 tex = mix(tex_a, tex_b, blend_ab);
	tex = mix(tex, tex_c, blend_cd * 0.55);
	tex = mix(tex, tex_d, fbm(world_xz * 0.051 + vec2(71.0, 19.0)) * 0.38);

	float macro_tint = fbm(world_xz * 0.006 + vec2(5.0, 11.0));
	tex *= 0.92 + macro_tint * 0.16;
	return mix(tex, grass_base.rgb, macro_variation * 0.25);
}

vec3 sample_debug_tile_color(vec2 world_xz) {
	vec2 tile_coord = floor(world_xz / cell_size);
	vec2 tile_uv = (tile_coord + vec2(0.5)) / grid_size;
	if (tile_uv.x < 0.0 || tile_uv.y < 0.0 || tile_uv.x > 1.0 || tile_uv.y > 1.0) {
		return grass_base.rgb;
	}
	return texture(debug_tile_map, tile_uv).rgb;
}

float get_land_cover(vec2 world_xz) {
	vec2 tile_coord = floor(world_xz / cell_size);
	vec2 tile_uv = (tile_coord + vec2(0.5)) / grid_size;
	if (tile_uv.x < 0.0 || tile_uv.y < 0.0 || tile_uv.x > 1.0 || tile_uv.y > 1.0) {
		return 0.0;
	}
	return texture(land_cover_mask, tile_uv).r;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 world_xz = world_pos.xz;
	float cover = 1.0;

	if (use_land_cover_mask > 0.5) {
		cover = get_land_cover(world_xz);
		if (cover < 0.05) {
			discard;
		}
	}

	bool is_building_pad = cover < 0.85;
	vec3 proc = is_building_pad ? procedural_building_pad(world_xz) : procedural_grass(world_xz);
	vec3 grass = proc;

	if (use_grass_texture > 0.5) {
		vec3 tex = sample_grass_texture(world_xz, meters_per_tile, uv_distortion);
		if (is_building_pad) {
			vec3 warm_tex = mix(tex, pad_light.rgb, 0.62);
			grass = mix(proc, warm_tex, pad_texture_strength);
		} else {
			grass = mix(proc, tex, texture_strength);
		}
	}

	float boost = is_building_pad ? pad_brightness_boost : brightness_boost;
	grass *= 1.0 + boost;

	vec3 debug_color = grass;
	if (use_debug_tile_map > 0.5) {
		debug_color = sample_debug_tile_color(world_xz);
	}

	ALBEDO = mix(grass, debug_color, debug_overlay_strength);
}
