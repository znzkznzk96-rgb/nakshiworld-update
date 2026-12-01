shader_type canvas_item;
// 5번 낚시터 수면 위 전등 반사: 천장 형광등의 실제 화면 위치를 수면 평면에 거울상으로 옮긴 세로 줄기.
// lamps[i] = (중심 x, 반사 중심 y, 가로 반폭, 세로 반길이) — 모두 이 사각형 로컬 px.
uniform vec4 lamps[9];
uniform vec2 rect_size = vec2(414.0, 287.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void fragment() {
	float t = TIME;
	vec2 uv = lp / rect_size;
	float x_fade = smoothstep(0.0, 0.12, uv.x);
	float cy = floor(lp.y / 3.0);
	float wave = sin(cy * 0.9 - t * 1.6) * 3.0 + sin(cy * 0.37 + t * 0.9) * 4.0;
	float a = 0.0;
	for (int i = 0; i < 9; i++) {
		vec4 L = lamps[i];
		float dx = (lp.x - L.x + wave * (0.4 + 0.6 * smoothstep(0.0, 1.0, L.w / 40.0))) / L.z;
		float dy = (lp.y - L.y) / L.w;
		float body = (1.0 - smoothstep(0.55, 1.0, abs(dx))) * (1.0 - smoothstep(0.35, 1.0, abs(dy)));
		float seg = step(0.22, h(cy * 0.7 + float(i) * 13.0 + floor(t * 1.3 + float(i))));
		a += body * mix(0.45, 1.0, seg) * 0.55;
	}
	a = clamp(a, 0.0, 0.7) * x_fade;
	// 수면선에 가까울수록 은은히 번지는 전등색 물빛
	float wash = (0.04 + 0.08 * smoothstep(0.0, 1.0, uv.y)) * x_fade * smoothstep(0.0, 0.25, uv.y);
	vec3 lamp = vec3(1.0, 0.88, 0.42);
	COLOR = vec4(lamp, clamp(a + wash, 0.0, 0.75));
}
