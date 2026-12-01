shader_type canvas_item;
// 5번 낚시터 물 경계: 찌가 닿는 수면선(맨 위 가는 빛줄기)과 그 아래 한 단 어두운 물.
uniform float edge_x = 390.0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float t = TIME;
	float wob = sin(lp.x * 0.05 - t * 1.2) * 1.2 + sin(lp.x * 0.017 + t * 0.7) * 1.6;
	float y = lp.y - wob;
	float x_fade = smoothstep(edge_x - 10.0, edge_x + 20.0, lp.x);
	float line = (1.0 - smoothstep(0.0, 3.0, abs(y - 2.0))) * 0.55;
	float glint = step(0.72, sin(lp.x * 0.09 + t * 0.9) * 0.5 + 0.5) * (1.0 - smoothstep(0.0, 5.0, abs(y - 4.0))) * 0.35;
	float shade = smoothstep(0.0, 22.0, y) * 0.22;
	vec3 light = vec3(0.78, 0.95, 0.9);
	float a_line = clamp(line + glint, 0.0, 1.0) * x_fade;
	vec3 col = mix(vec3(0.0, 0.05, 0.08), light, a_line / max(a_line + shade, 0.001));
	COLOR = vec4(col, clamp(a_line + shade, 0.0, 1.0));
}
