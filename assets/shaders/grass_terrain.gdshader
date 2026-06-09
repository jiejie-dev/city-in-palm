shader_type spatial;
render_mode cull_disabled;

uniform float debug_overlay_strength : hint_range(0.0, 1.0) = 0.0;
uniform float grass_tiling : hint_range(0.05, 4.0) = 0.35;
uniform vec4 grass_base : source_color = vec4(0.22, 0.42, 0.16, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.14, 0.30, 0.10, 1.0);
uniform vec4 grass_light : source_color = vec4(0.30, 0.52, 0.22, 1.0);
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_grass_texture : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec4 v_color;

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

vec3 procedural_grass_albedo(vec2 world_xz, float height) {
	vec2 uv = world_xz * grass_tiling;
	float macro = fbm(uv * 0.45);
	float patch = fbm(uv * 1.8 + vec2(17.3, 4.1));
	float blade = noise2d(uv * 18.0);
	float blade_dir = noise2d(uv * vec2(24.0, 6.5) + vec2(3.7, 9.2));

	vec3 color = mix(grass_dark.rgb, grass_base.rgb, macro);
	color = mix(color, grass_light.rgb, patch * 0.55);
	color += vec3(0.0, blade * 0.04, 0.0);
	color += vec3(blade_dir * 0.025, blade_dir * 0.02, blade_dir * 0.01);

	// 缓坡/高地略加深，避免格子感，仅随高度连续变化
	float height_shade = clamp((height - 0.5) * 0.06, 0.0, 0.12);
	color *= 1.0 - height_shade;

	return color;
}

vec3 sample_grass_texture(vec2 world_xz) {
	vec2 uv = world_xz * grass_tiling;
	vec3 tex_color = texture(grass_albedo, uv).rgb;
	return tex_color * mix(grass_dark.rgb, grass_light.rgb, 0.5);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR;
}

void fragment() {
	vec2 world_xz = world_pos.xz;
	vec3 grass = procedural_grass_albedo(world_xz, world_pos.y);

	if (use_grass_texture > 0.5) {
		vec3 tex_grass = sample_grass_texture(world_xz);
		grass = mix(grass, tex_grass, 0.85);
	}

	vec3 debug_color = v_color.rgb;
	ALBEDO = mix(grass, debug_color, debug_overlay_strength);

	if (use_grass_texture > 0.5) {
		vec2 uv = world_xz * grass_tiling;
		NORMAL_MAP = texture(grass_normal, uv).rgb;
		NORMAL_MAP_DEPTH = 0.35;
	}

	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
