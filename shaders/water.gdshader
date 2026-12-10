shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;
uniform vec4 shallow_col : source_color = vec4(0.10, 0.30, 0.38, 0.86);
uniform vec4 deep_col : source_color = vec4(0.015, 0.06, 0.12, 0.96);
uniform float daylight = 1.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float wave(vec2 p, float t) {
	return sin(p.x * 0.35 + t * 0.8) * 0.5 + sin(p.y * 0.27 - t * 0.6) * 0.5 + sin((p.x + p.y) * 0.12 + t * 0.35) * 0.5;
}
void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.55;
	float h = wave(p, t);
	float h2 = wave(p + vec2(0.7, 0.5), t);
	vec3 n = normalize(vec3((h - h2) * 0.35, 1.0, (h2 - h) * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_col.rgb, shallow_col.rgb, fres * 0.85 + 0.15);
	ALPHA = mix(deep_col.a, shallow_col.a, fres);
	ROUGHNESS = mix(0.34, 0.08, daylight);
	METALLIC = 0.15 * mix(0.15, 1.0, daylight);
	SPECULAR = 0.65 * mix(0.22, 1.0, daylight);
	EMISSION = vec3(0.02, 0.05, 0.08) * (0.4 + 0.6 * fres) * mix(0.25, 1.0, daylight);
	ALBEDO *= mix(0.16, 1.0, daylight);
}
