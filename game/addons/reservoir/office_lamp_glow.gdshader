shader_type canvas_item;
// 5번 낚시터 수면 위 전등 잔상: 배경의 지그재그 물길(마스크)을 따라 퍼지고, 멀수록 옅다.
// glow_map: R = 잔상 세기(물가에서 먼 줄기, 멀수록 옅음), G = 물 마스크. 만든 법: docs/art/spot5-office-20261201/bake_lamp_glow.py
uniform sampler2D glow_map : filter_linear, repeat_disable;
uniform vec2 rect_size = vec2(414.0, 437.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void fragment() {
	float t = TIME;
	vec2 uv = lp / rect_size;
	float cy = floor(lp.y / 3.0);
	float wave = sin(cy * 0.9 - t * 1.6) * 3.0 + sin(cy * 0.37 + t * 0.9) * 4.0;
	vec2 suv = vec2(uv.x + wave / rect_size.x * 0.6, uv.y);
	float glow = texture(glow_map, suv).r;
	float water = texture(glow_map, uv).g;
	float seg = step(0.25, h(cy * 0.7 + floor(t * 1.3 + floor(lp.x / 40.0))));
	float a = (glow * mix(0.5, 1.0, seg) * 0.75 + glow * 0.12) * water;
	COLOR = vec4(1.0, 0.88, 0.42, clamp(a, 0.0, 0.7));
}
