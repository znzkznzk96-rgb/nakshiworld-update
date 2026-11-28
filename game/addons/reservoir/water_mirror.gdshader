shader_type canvas_item;
// 물가 바로 아래에 건물·땅을 거꾸로 비추는 띠. 일렁이며 아래로 갈수록 사라지고, 맨 위에는 물가 거품 줄이 있다.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float shore_v = 0.7;                       // 물 시작선의 화면 세로 위치(0~1)
uniform vec2 v_per_px = vec2(0.0037, 0.0015);      // 로컬 1px이 화면 UV에서 차지하는 크기
uniform vec4 water_tint : source_color = vec4(0.1, 0.45, 0.62, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float band_px = 100.0;

varying vec2 lp;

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

	// 물가 거품: 맨 위 몇 픽셀, 끊어지며 출렁
	// 거품: 가는 가로 줄 두 겹. 끊김은 일정한 길이의 조각으로, 가장자리는 또렷하게.
	float edge = d + wob * 1.4 + sin(lp.x * 0.07 + t * 0.6) * 1.2;
	float seg1 = step(0.28, 0.5 + 0.5 * sin(lp.x * 0.16 - t * 0.7 + sin(lp.x * 0.04) * 2.5));
	float line1 = smoothstep(3.6, 2.4, edge) * smoothstep(-0.5, 0.5, edge) * seg1;
	float edge2 = d - 9.0 + wob * 2.0 + sin(lp.x * 0.05 - t * 0.5) * 1.5;
	float seg2 = step(0.55, 0.5 + 0.5 * sin(lp.x * 0.11 + t * 0.55 + 1.7));
	float line2 = smoothstep(1.6, 0.8, abs(edge2)) * seg2 * 0.8;
	float foam = clamp(line1 + line2, 0.0, 1.0);
	col = mix(col, vec3(0.96, 0.99, 1.0), foam);
	a = max(a, foam * 0.95);

	COLOR = vec4(col, a);
}
