shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 4.0) = 1.35;
uniform float darken : hint_range(0.0, 1.0) = 0.42;

void fragment() {
	vec4 blurred = textureLod(screen_texture, SCREEN_UV, strength);
	COLOR = vec4(blurred.rgb * (1.0 - darken), 1.0);
}
