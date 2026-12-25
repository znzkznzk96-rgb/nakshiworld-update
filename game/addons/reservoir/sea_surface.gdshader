shader_type canvas_item;
// 낚시터 수면: 이미 그려진 바다 위에 (1) 수평선 위 풍경을 일렁이며 거꾸로 비추고 (2) 해가 비친 쪽에 작은 반짝임 조각을 깜빡이게 하고 (3) 은은한 물결 명암을 더한다.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float shore_v = 0.5;                     // 수면 맨 위(수평선)의 화면 세로 위치(0~1)
uniform vec2 v_per_px = vec2(0.001, 0.001);      // 로컬 1px이 화면 UV에서 차지하는 크기
uniform float band_px = 250.0;                   // 수면 띠 높이(로컬 px)
uniform float sun_x = 0.6;                       // 반짝임이 몰리는 가로 위치(0~1)
uniform vec4 glint_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float cell_w = 22.0;
uniform float cell_h = 8.0;
uniform float reflect_amount : hint_range(0.0, 1.0) = 0.5;
uniform float glint_amount : hint_range(0.0, 1.0) = 1.0;
uniform float band_amount : hint_range(0.0, 1.0) = 1.0;
uniform float bottom_fade : hint_range(0.0, 1.0) = 0.0;
uniform float wobble_amount : hint_range(0.0, 4.0) = 1.0;
uniform float flow_speed : hint_range(0.0, 4.0) = 1.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float reflect_scale = 1.18;              // 클수록 반사가 작아진다. 배경 그림에 그려 둔 반사와 같은 비율이라야 겹쳐 보이지 않는다
uniform float reflect_xs = 1.0;                  // 클수록 반사가 가로로도 작아진다
uniform float reflect_cx = 0.5;                  // 반사가 줄어드는 기준 가로 위치(0~1)
uniform sampler2D water : filter_nearest, repeat_disable, hint_default_white;   // 물이 있는 도트(흰색)
uniform vec4 water_rect = vec4(0.0, 0.0, 1.0, 1.0);   // 이 띠가 배경 그림에서 차지하는 자리(0~1)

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
	float ft = t * flow_speed;
	float wob = (sin(lp.x * 0.05 + d * 0.16 - ft * 1.4) * 0.6 + sin(lp.x * 0.021 - d * 0.1 + ft * 0.8) * 0.4) * wobble_amount;

	// 반사: 수평선 위를 뒤집어 읽는다(가까울수록 더 위쪽까지, 흔들림도 커짐)
	float src = d * reflect_scale + 2.0 + wob * (1.5 + depth * 6.0);
	vec2 ruv = vec2(reflect_cx + (SCREEN_UV.x - reflect_cx) * reflect_xs + wob * v_per_px.x * (1.0 + depth * 5.0), shore_v - max(src, 0.0) * v_per_px.y);
	vec3 refl = texture(screen_tex, ruv).rgb;
	float k = reflect_amount * (1.0 - smoothstep(0.0, 1.0, depth) * 0.7);
	vec3 col = mix(base, refl, k);

	// 물결 명암(가로 띠)
	float band = sin(d * 0.35 + wob * 1.3 - t * 0.9);
	col += (band * 0.5 + 0.5 - 0.5) * 0.05 * band_amount;


	float wet = texture(water, water_rect.xy + UV * water_rect.zw).r;
	float y_top = smoothstep(0.0, 0.06, UV.y);
	float y_bot = bottom_fade > 0.0 ? 1.0 - smoothstep(1.0 - bottom_fade, 1.0, UV.y) : 1.0;
	COLOR = vec4(col, wet * y_top * y_bot);
}
