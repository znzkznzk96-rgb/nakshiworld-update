shader_type canvas_item;
// 낚시터 수면: 이미 그려진 바다 위에 (1) 수평선 위 풍경을 일렁이며 거꾸로 비추고 (2) 해가 비친 쪽에 작은 반짝임 조각을 깜빡이게 하고 (3) 은은한 물결 명암을 더한다.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float shore_v = 0.5;                     // 수면 맨 위(수평선)의 화면 세로 위치(0~1)
uniform vec2 v_per_px = vec2(0.001, 0.001);      // 로컬 1px이 화면 UV에서 차지하는 크기
uniform float band_px = 250.0;                   // 수면 띠 높이(로컬 px)
uniform float sun_x = 0.6;                       // 반짝임이 몰리는 가로 위치(0~1)
uniform vec4 glint_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float cell_w = 16.0;
uniform float cell_h = 5.0;
uniform float reflect_amount : hint_range(0.0, 1.0) = 0.5;
uniform float glint_amount : hint_range(0.0, 1.0) = 1.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float left_fade : hint_range(0.0, 1.0) = 0.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

void fragment() {
	float d = lp.y;
	float t = TIME;
	float depth = clamp(d / band_px, 0.0, 1.0);
	vec3 base = texture(screen_tex, SCREEN_UV).rgb;

	// 일렁임
	float wob = sin(lp.x * 0.05 + d * 0.16 - t * 1.4) * 0.6 + sin(lp.x * 0.021 - d * 0.1 + t * 0.8) * 0.4;

	// 반사: 수평선 위를 뒤집어 읽는다(가까울수록 더 위쪽까지, 흔들림도 커짐)
	float src = d * 0.7 + 2.0 + wob * (1.5 + depth * 6.0);
	vec2 ruv = vec2(SCREEN_UV.x + wob * v_per_px.x * (1.0 + depth * 5.0), shore_v - max(src, 0.0) * v_per_px.y);
	vec3 refl = texture(screen_tex, ruv).rgb;
	float k = reflect_amount * (1.0 - smoothstep(0.0, 1.0, depth) * 0.7);
	vec3 col = mix(base, refl, k);

	// 물결 명암(가로 띠)
	float band = sin(d * 0.35 + wob * 1.3 - t * 0.9);
	col += (band * 0.5 + 0.5 - 0.5) * 0.05;

	// 햇빛 반짝임: 짧은 가로 조각이 깜빡. 해 위치 근처에 촘촘, 밤에는 줄어듦.
	vec2 cell = vec2(floor((lp.x + 3.0 * sin(d * 0.2 + t * 0.4)) / cell_w), floor(d / cell_h));
	float r = hash(cell);
	float sun = exp(-pow((UV.x - sun_x) * 3.0, 2.0));
	float on = step(1.0 - (0.025 + 0.2 * sun) * (1.0 - depth * 0.35), r);
	float tw = 0.5 + 0.5 * sin(t * (1.8 + r * 3.0) + r * 60.0);
	float within = fract((lp.x) / cell_w + r * 3.0);
	float dash = step(0.15, within) * step(within, 0.8);
	float glint = on * tw * dash * glint_amount * (1.0 - night * 0.85);
	col = mix(col, glint_color.rgb, clamp(glint, 0.0, 1.0));

	float x_fade = left_fade > 0.0 ? smoothstep(0.0, left_fade, UV.x) : 1.0;
	float y_top = smoothstep(0.0, 0.06, UV.y);
	COLOR = vec4(col, x_fade * y_top);
}
