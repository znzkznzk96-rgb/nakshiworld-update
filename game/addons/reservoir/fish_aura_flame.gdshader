shader_type canvas_item;
render_mode unshaded, blend_disabled;      // 도트 칸 하나가 점 하나인 작은 방에서 계산하고, 그 그림을 키워 화면에 얹는다
// 등급 오라: 물고기 윤곽에서 뒤·위로 일렁이며 피어오르는 도트 불꽃. mask는 지금 몸짓 그대로의 물고기 그림자다.
// 칸마다 흐름을 거슬러 올라가며 몸에 닿는 거리를 재고, 그 거리로 세 가지 빛(속·가운데·바깥)을 나눈다
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform int grade = 1;
uniform float time = 0.0;
uniform vec2 flow = vec2(0.0, -1.0);      // 불꽃이 흘러가는 쪽(칸)
uniform float surge = 0.0;      // 돌진·몸부림칠 때 1
uniform float power = 1.0;      // 피어오르는 정도
uniform vec2 body = vec2(80.0, 20.0);      // 몸 길이와 절반 높이(칸)
uniform vec4 cue_rect;      // 몸짓 표시와 줄 게이지 둘레에서는 옅어진다
uniform vec4 hud_rect;
uniform float cue_strength = 0.0;
varying vec2 place;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
float fish(vec2 p, vec2 size) { return texture(mask, (p + 0.5) / size).a; }
float fade(vec4 r) { vec2 d = max(max(r.xy - place, vec2(0.0)), place - r.xy - r.zw); return mix(0.04, 1.0, smoothstep(2.0, 12.0, length(d))); }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0, 1.0) / 3.0) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void vertex() { place = VERTEX; }
void fragment() {
	vec2 size = vec2(textureSize(mask, 0)), p = floor(UV * size);
	float here = fish(p, size), b = dots(p);
	vec2 side = vec2(-flow.y, flow.x);
	// 등급마다 다른 길이·결·빠르기: 레어 물결, 유니크 결정 조각, 전설 불길, 신화 오로라 자락
	float reach = grade == 1 ? 14.0 : grade == 2 ? 21.0 : grade == 3 ? 29.0 : 38.0;
	reach *= power * (1.0 + 0.35 * surge) * clamp(body.x / 85.0, 0.8, 1.5);
	float along = dot(p, side), up = dot(p, flow), n;
	if (grade == 1) { n = noise(vec2(along * 0.115 + sin(up * 0.16 - time * 3.0) * 0.55, up * 0.050 - time * 1.5)); n = n * n * 1.25; }
	else if (grade == 2) {      // 각진 조각: 폭이 다른 삼각 기둥
		float w = 6.0, k = floor(along / w + 0.35 * sin(floor(time * 6.0))), t = fract(along / w + 0.35 * sin(floor(time * 6.0)));
		n = (0.25 + 0.85 * hash(vec2(k, floor(time * 5.0 + hash(vec2(k, 3.0)) * 4.0)))) * (1.0 - abs(t - 0.5) * 1.7);
	}
	else if (grade == 3) { float lick = noise(vec2(along * 0.145 + noise(vec2(up * 0.10 - time * 2.6, 4.0)) * 1.9, up * 0.062 - time * 2.9)); n = pow(lick, 1.7) * 1.75; }
	else { float w = sin(along * 0.085 + time * 1.3 + sin(up * 0.07 - time * 1.9) * 1.6); n = 0.30 + 0.62 * w * w * (0.55 + 0.75 * noise(vec2(along * 0.06 - time * 0.4, up * 0.03 - time * 1.1))); }
	float len = reach * clamp(n, 0.0, 1.25), hit = 99.0;
	float bend = (grade == 3 ? 3.4 : grade == 4 ? 4.6 : grade == 2 ? 0.0 : 2.2);
	if (here < 0.5) {
		for (int i = 1; i <= 60; i++) {
			float d = float(i);
			if (d > len) { break; }
			vec2 q = p - flow * d + side * sin(d * 0.20 - time * 5.0 + along * 0.05) * bend * d / 34.0;
			if (fish(q, size) > 0.5) { hit = d; break; }
		}
	}
	float heat = hit < 90.0 ? 1.0 - hit / max(len, 1.0) : 0.0;
	float rim = 0.0, halo = 0.0;      // 몸에 붙은 빛 두 칸과 그 밖으로 번지는 옅은 빛
	if (here < 0.5) {
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 0.5236; vec2 o = vec2(cos(a), sin(a));
			rim = max(rim, step(0.5, fish(p + round(o * 1.2), size)));
			if (grade >= 2) { rim = max(rim, step(0.5, fish(p + round(o * 2.1), size)) * 0.62); }
			halo += step(0.5, fish(p + round(o * 5.0), size)) + step(0.5, fish(p + round(o * 9.0), size)) * 0.6;
		}
		halo = clamp(halo / 12.0, 0.0, 1.0);
	}
	vec3 core, mid, rimc, out_;
	if (grade == 1) { core = vec3(0.86, 1.0, 1.0); mid = vec3(0.26, 0.84, 1.0); out_ = vec3(0.08, 0.42, 0.95); }
	else if (grade == 2) { core = vec3(1.0, 0.90, 1.0); mid = vec3(0.84, 0.36, 1.0); out_ = vec3(0.42, 0.12, 0.86); }
	else if (grade == 3) { core = vec3(1.0, 0.98, 0.74); mid = vec3(1.0, 0.74, 0.16); out_ = vec3(0.94, 0.34, 0.06); }
	else { float h = fract(dot(p, vec2(0.0105, 0.0060)) - time * 0.20); core = vec3(1.0); mid = mix(hue(h), vec3(1.0), 0.22); out_ = hue(h + 0.13) * vec3(0.86, 0.72, 1.0); }
	float v = heat > 0.0 ? heat + (b - 0.5) * 0.20 : 0.0;
	vec4 c = vec4(0.0);
	if (halo > 0.0) { float a = floor(halo * (0.42 + 0.10 * sin(time * 3.0)) * 5.0 + b) / 5.0; c = vec4(mid, a * (grade == 1 ? 0.30 : 0.42)); }
	if (v > 0.06) { c = vec4(out_, 0.80); }
	if (v > 0.34) { c = vec4(mid, 0.94); }
	if (v > 0.70) { c = vec4(core, 1.0); }
	if (rim > 0.5) { c = vec4(rim > 0.9 ? mix(mid, core, 0.45 + 0.35 * sin(time * 4.0 + along * 0.12)) : mid, 0.95); }
	c.a *= power * min(mix(1.0, fade(cue_rect), cue_strength), fade(hud_rect));
	COLOR = c;
}
