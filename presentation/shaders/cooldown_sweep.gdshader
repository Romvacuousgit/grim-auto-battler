shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 veil_color : source_color = vec4(0.03, 0.02, 0.025, 0.66);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float angle = atan(centered.x, -centered.y);
	float sweep = angle / TAU + 0.5;
	float veil = step(progress, sweep);
	COLOR = vec4(veil_color.rgb, veil_color.a * veil);
}
