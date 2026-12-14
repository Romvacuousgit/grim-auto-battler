shader_type canvas_item;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, blend.x), mix(c, d, blend.x), blend.y);
}

void fragment() {
	vec2 uv = UV;
	float grain = noise(uv * vec2(140.0, 90.0));
	float fiber = noise(uv * vec2(28.0, 8.0));
	float stain = noise(uv * vec2(6.5, 4.5));
	vec3 paper = vec3(0.60, 0.46, 0.31);
	paper += (grain - 0.5) * 0.045;
	paper += (fiber - 0.5) * 0.03;
	paper = mix(paper, vec3(0.40, 0.28, 0.16), smoothstep(0.62, 0.92, stain) * 0.28);
	float rim = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float ragged = noise(vec2(uv.x * 46.0, uv.y * 22.0));
	float tear = 0.008 + ragged * 0.012;
	if (rim < tear) {
		discard;
	}
	float burn = smoothstep(tear, tear + 0.05, rim);
	float scorch = smoothstep(tear + 0.008, tear + 0.028, rim);
	paper = mix(vec3(0.14, 0.05, 0.03), paper, burn);
	paper = mix(vec3(0.30, 0.13, 0.06), paper, scorch);
	float vignette = smoothstep(0.0, 0.38, rim);
	paper *= mix(0.72, 1.0, vignette);
	COLOR = vec4(paper, 1.0);
}
