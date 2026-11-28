shader_type canvas_item;
// 마을 물: 깊이 색 + 밀려오는 흰 파도 줄 + 햇빛 반짝임(작은 가로 조각) + 물가 거품. 화면 반사는 쓰지 않는다(얼룩 방지).
uniform float scroll = 0.0;
uniform vec4 shallow_color : source_color = vec4(0.12, 0.58, 0.64, 1.0);
uniform vec4 mid_color : source_color = vec4(0.05, 0.36, 0.52, 1.0);
uniform vec4 deep_color : source_color = vec4(0.02, 0.17, 0.34, 1.0);
uniform float depth_px = 300.0;
uniform float sun_x = 0.68;          // 햇빛이 몰리는 가로 위치(0~1, 물 폭 기준)
uniform float width_px = 300.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float d = lp.y;
	float x = lp.x + scroll;
	float t = TIME;
	float depth = clamp(d / depth_px, 0.0, 1.0);

	// 깊이 색: 물가 청록 → 중간 청 → 짙은 남청
	vec3 col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.0, 0.45, depth));
	col = mix(col, deep_color.rgb, smoothstep(0.35, 1.0, depth));

	// 큰 물결 명암(저주파 노이즈가 천천히 흐름)
	float swell = vnoise(vec2(x * 0.018 + t * 0.12, d * 0.035 - t * 0.06));
	col *= 0.86 + swell * 0.3;

	// 밀려오는 파도 줄: 물가 쪽으로 천천히 움직이는 흰 줄. 끊어지고 굽이친다.
	float wob = sin(x * 0.04 + d * 0.05 + t * 0.6) * 4.0 + sin(x * 0.095 - t * 0.8) * 1.8;
	float lane = (d + wob) * 0.028 + t * 0.085;
	float band = fract(lane);
	float crest = smoothstep(0.86, 0.97, band) * smoothstep(1.0, 0.97, band);
	float broken = smoothstep(0.42, 0.7, vnoise(vec2(x * 0.03 + floor(lane) * 7.3, floor(lane) * 3.1 + t * 0.05)));
	float crest_vis = crest * broken * mix(0.9, 0.35, depth);
	col = mix(col, vec3(0.9, 0.98, 1.0), clamp(crest_vis, 0.0, 1.0) * 0.8);
	// 파도 바로 뒤 어두운 골
	col *= 1.0 - smoothstep(0.55, 0.86, band) * (1.0 - smoothstep(0.86, 0.97, band)) * 0.12 * broken;

	// 햇빛 반짝임: 가로로 짧은 조각이 깜빡. 해 위치 근처에 더 촘촘.
	vec2 cell = vec2(floor(x / 7.0), floor(d / 3.0));
	float r = hash(cell);
	float sun = exp(-pow((lp.x / width_px - sun_x) * 2.6, 2.0));
	float on = step(1.0 - (0.04 + 0.2 * sun) * (1.0 - depth * 0.45), r);
	float tw = 0.5 + 0.5 * sin(t * (2.0 + r * 3.0) + r * 60.0);
	float dash = step(0.35, fract(x / 7.0 + r * 3.0)) * step(fract(x / 7.0 + r * 3.0), 0.9);
	col += vec3(1.0, 0.93, 0.7) * on * tw * dash * 0.75;

	// 물가 거품
	float foam = smoothstep(8.0, 0.0, d + wob * 0.5 + vnoise(vec2(x * 0.08, t * 0.3)) * 4.0);
	col = mix(col, vec3(0.94, 0.99, 1.0), foam * 0.7);

	COLOR = vec4(col, 1.0);
}
