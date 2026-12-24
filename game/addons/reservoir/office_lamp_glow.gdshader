shader_type canvas_item;
// 5번 낚시터 수면 위 전등 잔상: 배경의 지그재그 물길(마스크)을 따라 퍼지고 멀수록 옅다.
// 물결 모양은 규칙적 사인파가 아니라 가로로 긴 불규칙 노이즈(끊기고 흩어지는 반사)로 만든다.
// glow_map: R = 잔상 세기, G = 물 마스크. 만든 법: docs/art/spot5-office-20261201/bake_lamp_glow.py
uniform sampler2D glow_map : filter_linear, repeat_disable;
uniform float flick = 1.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.88, 0.42, 1.0); // 조명 시간대에 따라 바뀐다
uniform vec2 rect_size = vec2(414.0, 437.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float t = TIME;
	vec2 uv = lp / rect_size;
	// 줄기가 옆으로 불규칙하게 흩어짐(가까울수록 크게)
	float near = smoothstep(0.0, 1.0, uv.y);
	float jitter = (vnoise(vec2(lp.y * 0.12, t * 0.7)) - 0.5) * 2.0 * (3.0 + 9.0 * near);
	vec2 suv = vec2(uv.x + jitter / rect_size.x, uv.y);
	float px = 5.0 / rect_size.x;
	float glow = (texture(glow_map, suv).r * 2.0 + texture(glow_map, suv + vec2(px, 0.0)).r + texture(glow_map, suv - vec2(px, 0.0)).r) * 0.25;
	float water = texture(glow_map, uv).g;
	// 가로로 긴 반사 조각: 가로 방향은 느리게, 세로 방향은 촘촘하게 바뀌는 노이즈가 흘러감
	float n = vnoise(vec2(lp.x * 0.035 + t * 0.15, lp.y * 0.55 - t * 0.9));
	float n2 = vnoise(vec2(lp.x * 0.09 - t * 0.2, lp.y * 0.23 + t * 0.5));
	float shimmer = smoothstep(0.15, 0.85, n * 0.65 + n2 * 0.35);
	float a = glow * mix(0.35, 1.0, shimmer) * 0.75 * water * flick;
	COLOR = vec4(glow_color.rgb, clamp(a, 0.0, 0.65));
}
