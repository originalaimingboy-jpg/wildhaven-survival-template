shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float coverage = 0.42;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.0032 + vec2(TIME * 0.0045, TIME * 0.0015);
	float n = fbm(p);
	float m = smoothstep(coverage, coverage + 0.20, n);
	float d = smoothstep(0.0, 0.32, n);
	vec3 col = mix(vec3(0.55, 0.60, 0.68), vec3(1.0), d) * tint;
	ALBEDO = col;
	ALPHA = m * 0.80;
	ROUGHNESS = 1.0;
}
