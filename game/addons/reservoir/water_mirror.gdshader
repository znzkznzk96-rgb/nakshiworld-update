shader_type canvas_item;
// 물가 바로 아래에 건물·땅을 거꾸로 비추는 띠. 일렁이며 아래로 갈수록 사라지고, 맨 위에는 물가 거품 줄이 있다.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float shore_v = 0.7;                       // 물 시작선의 화면 세로 위치(0~1)
uniform vec2 v_per_px = vec2(0.0037, 0.0015);      // 로컬 1px이 화면 UV에서 차지하는 크기
uniform vec4 water_tint : source_color = vec4(0.1, 0.45, 0.62, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float band_px = 100.0;

varying vec2 lp;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float vn(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float d = lp.y;
	float t = TIME;
	float fade = 1.0 - smoothstep(0.0, 1.0, d / band_px);

	// 일렁임: 가로로 흔들리고, 세로로도 조금 출렁
	float wob = sin(lp.x * 0.11 + d * 0.35 - t * 1.6) * 0.6 + sin(lp.x * 0.047 - d * 0.2 + t * 0.9) * 0.4;
	float sy = d * 0.8 + wob * 1.6;
	vec2 ruv = vec2(SCREEN_UV.x + wob * v_per_px.x * (1.0 + d * 0.06), shore_v - max(sy, 0.0) * v_per_px.y);
	vec3 refl = texture(screen_tex, ruv).rgb;

	// 물빛으로 물들이고 살짝 어둡게. 위에서 오는 가로 줄무늬로 결을 낸다.
	vec3 col = mix(refl, water_tint.rgb, 0.22) * 0.95;
	float ripple = 0.5 + 0.5 * sin(d * 1.9 + wob * 2.0 - t * 1.2);
	float a = fade * strength * (0.7 + 0.3 * ripple);


	COLOR = vec4(col, a);
}
