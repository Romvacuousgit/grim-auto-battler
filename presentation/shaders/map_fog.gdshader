shader_type canvas_item;

void fragment() {
	float fade = 1.0 - smoothstep(0.05, 1.0, UV.y);
	COLOR = vec4(0.07, 0.06, 0.07, 0.78 * fade);
}
