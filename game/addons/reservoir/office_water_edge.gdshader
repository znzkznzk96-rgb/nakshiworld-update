shader_type canvas_item;
// 5번 낚시터 물 경계: 일렁이는 수면선(거품 테두리) + 그 아래 물속 단면(깊어질수록 짙어지고 빛줄기가 가라앉음).
uniform float edge_x = 390.0;
uniform vec3 deep = vec3(0.01, 0.09, 0.13); // 물속 색(백룸은 방마다 다르다)
uniform float cell = 3.0; // 게임 1칸(원본 약 3px) 단위로 끊어 도트 느낌 유지
varying vec2 lp;
void vertex() { lp = VERTEX; }
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void fragment() {
	float t = TIME;
	float gx = floor(lp.x / cell) * cell;
	float wave = sin(gx * 0.045 - t * 1.3) * 3.0 + sin(gx * 0.017 + t * 0.8) * 4.0 + sin(gx * 0.11 - t * 2.1) * 1.2;
	float y = floor((lp.y - wave) / cell) * cell; // 수면선 기준 깊이
	float x_fade = smoothstep(edge_x - 8.0, edge_x + 24.0, lp.x);
	// 수면 위쪽 빛 띠(물 표면의 윤기)
	float above = smoothstep(-24.0, 0.0, y) * step(y, 0.0) * 0.16;
	// 거품 테두리(끊어진 흰 띠)
	float cut = step(0.35, h(floor(lp.x / 9.0) + floor(t * 1.5)));
	float foam = step(0.0, y) * (1.0 - step(cell * 1.5, y)) * (0.55 + 0.35 * cut);
	float rim = step(cell * 1.5, y) * (1.0 - step(cell * 3.0, y)) * 0.3;
	// 물속: 깊어질수록 짙게
	float depth = max(y, 0.0);
	float body = step(0.0, y) * (0.20 + 0.18 * smoothstep(0.0, 360.0, depth));
	// 물속 빛줄기(위에서 가라앉는 세로 줄무늬)
	float streak = sin(lp.x * 0.05 + sin(lp.x * 0.013 + t * 0.35) * 2.0 + t * 0.25) * 0.5 + 0.5;
	streak = smoothstep(0.62, 0.95, streak) * (1.0 - smoothstep(0.0, 260.0, depth)) * step(0.0, y) * 0.12;
	vec3 light = vec3(0.80, 0.97, 0.92);
	float a_light = clamp((foam + rim + streak + above) * x_fade, 0.0, 1.0);
	float a_body = body;
	float a = a_light + a_body * (1.0 - a_light);
	vec3 col = (light * a_light + deep * a_body * (1.0 - a_light)) / max(a, 0.001);
	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}
