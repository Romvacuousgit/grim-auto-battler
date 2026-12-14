shader_type canvas_item;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float grain = hash(floor(uv * vec2(220.0, 120.0)));
	float stain = hash(floor(uv * vec2(9.0, 6.0)));
	vec3 paper = vec3(0.58, 0.45, 0.30);
	paper += (grain - 0.5) * 0.07;
	paper = mix(paper, vec3(0.42, 0.30, 0.18), smoothstep(0.55, 0.95, stain) * 0.35);
	float rim = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float ragged = hash(vec2(floor(uv.x * 70.0), floor(uv.y * 36.0)));
	float tear = 0.012 + ragged * 0.018;
	if (rim < tear) {
		discard;
	}
	float burn = smoothstep(tear, tear + 0.045, rim);
	float scorch = smoothstep(tear + 0.01, tear + 0.03, rim);
	paper = mix(vec3(0.16, 0.05, 0.03), paper, burn);
	paper = mix(vec3(0.28, 0.12, 0.06), paper, scorch);
	float vignette = smoothstep(0.0, 0.42, rim);
	paper *= mix(0.62, 1.0, vignette);
	COLOR = vec4(paper, 1.0);
}
