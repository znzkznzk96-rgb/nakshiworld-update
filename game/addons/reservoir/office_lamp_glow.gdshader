shader_type canvas_item;
// 5번 낚시터 수면 위 전등색 잔상: 노란 형광등 빛이 수면에 가로로 끊긴 세로 줄기로 퍼지고, 수면선 쪽일수록 번진다.
varying vec2 lp;
uniform vec2 rect_size = vec2(414.0, 287.0);
void vertex() { lp = VERTEX; }
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void fragment() {
	float t = TIME;
	vec2 uv = lp / rect_size;
	float x_fade = smoothstep(0.0, 0.18, uv.x);
	float y_top = smoothstep(0.0, 0.25, uv.y);
	float near = smoothstep(0.0, 1.0, uv.y); // 수면선(아래)에 가까울수록 1
	// 전체에 깔리는 은은한 전등색 물빛
	float wash = (0.07 + 0.10 * near) * x_fade * y_top;
	// 전등 줄기: 3개 광원 아래 세로 줄기가 물결에 끊김
	float cy = floor(lp.y / 3.0);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float cx = rect_size.x * (0.50 + 0.2 * fi) + sin(cy * 0.35 + t * 0.9 + fi * 2.0) * (2.0 + 4.0 * near);
		float w = 10.0 + 14.0 * near;
		float d = abs(lp.x - cx) / w;
		float seg = step(0.30, h(cy * 0.7 + fi * 13.0 + floor(t * 1.2 + fi)));
		a += (1.0 - smoothstep(0.35, 1.0, d)) * seg * (0.12 + 0.30 * near);
	}
	a = clamp(a, 0.0, 0.5) * x_fade * y_top;
	vec3 lamp = vec3(1.0, 0.86, 0.38);
	float al = clamp(wash + a, 0.0, 0.6);
	COLOR = vec4(lamp, al);
}
