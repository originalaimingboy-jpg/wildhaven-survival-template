shader_type canvas_item;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.15, 1.0));
	float v = smoothstep(0.42, 0.86, d);
	COLOR = vec4(0.0, 0.0, 0.0, v * 0.55);
}
