shader_type canvas_item;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float fade = 1.0 - smoothstep(0.9, 1.0, UV.y);
	float wisp = hash(floor(UV * vec2(90.0, 40.0)));
	float alpha = (0.42 + wisp * 0.18) * fade;
	COLOR = vec4(0.14, 0.15, 0.17, alpha);
}
