shader_type canvas_item;
// 5번 낚시터 수면 위 전등 잔상: 배경의 지그재그 물길(마스크)을 따라 부드럽게 퍼지고, 멀수록 옅다.
// glow_map: R = 잔상 세기, G = 물 마스크. 만든 법: docs/art/spot5-office-20261201/bake_lamp_glow.py
uniform sampler2D glow_map : filter_linear, repeat_disable;
uniform vec2 rect_size = vec2(414.0, 437.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float t = TIME;
	vec2 uv = lp / rect_size;
	// 물결에 따라 줄기가 살랑이며 옆으로 흔들림(연속 함수, 계단 없음)
	float wave = sin(lp.y * 0.21 - t * 1.4) * 3.0 + sin(lp.y * 0.083 + t * 0.8) * 4.5;
	vec2 suv = vec2(uv.x + wave / rect_size.x, uv.y);
	// 가로로 살짝 번지게 3점 평균
	float px = 4.0 / rect_size.x;
	float glow = (texture(glow_map, suv).r * 2.0 + texture(glow_map, suv + vec2(px, 0.0)).r + texture(glow_map, suv - vec2(px, 0.0)).r) * 0.25;
	float water = texture(glow_map, uv).g;
	// 부드러운 일렁임 명암(가로 물결을 따라 밝기가 오르내림)
	float shimmer = 0.78 + 0.22 * sin(lp.y * 0.33 - t * 1.7 + sin(lp.x * 0.05 + t * 0.6) * 2.0);
	float a = glow * shimmer * 0.7 * water;
	COLOR = vec4(1.0, 0.88, 0.42, clamp(a, 0.0, 0.65));
}
