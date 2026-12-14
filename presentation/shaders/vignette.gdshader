shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float edge = smoothstep(0.22, 0.78, length(p * vec2(1.15, 1.25)));
	COLOR = vec4(0.01, 0.008, 0.012, edge * 0.78);
}
