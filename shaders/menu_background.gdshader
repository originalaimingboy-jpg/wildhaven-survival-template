shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	float horizon = smoothstep(0.0, 1.0, uv.y);
	vec3 top = vec3(0.035, 0.045, 0.065);
	vec3 mid = vec3(0.10, 0.12, 0.13);
	vec3 low = vec3(0.16, 0.13, 0.09);
	vec3 col = mix(top, mid, smoothstep(0.0, 0.55, uv.y));
	col = mix(col, low, smoothstep(0.55, 1.0, uv.y));
	float glow = exp(-pow(length((uv - vec2(0.5, 0.62)) * vec2(1.4, 2.2)), 2.0) * 6.0);
	col += vec3(0.20, 0.14, 0.06) * glow;
	float vig = smoothstep(0.35, 0.95, length(uv - vec2(0.5)) * 1.25);
	col *= 1.0 - vig * 0.65;
	COLOR = vec4(col, 1.0);
}
