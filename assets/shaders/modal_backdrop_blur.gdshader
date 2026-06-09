shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float lod : hint_range(0.0, 6.0) = 2.5;
uniform vec4 tint_color : source_color = vec4(0.02, 0.03, 0.05, 0.45);

void fragment() {
	vec4 sample_color = textureLod(screen_texture, SCREEN_UV, lod);
	COLOR.rgb = mix(sample_color.rgb, tint_color.rgb, tint_color.a);
	COLOR.a = 1.0;
}
