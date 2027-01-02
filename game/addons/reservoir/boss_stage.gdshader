shader_type canvas_item;
render_mode unshaded;
// 주인전 배경. 뒤에 그려진 낚시터를 읽어 밝기는 그대로 두고 색과 모양만 싸움터로 바꾼다. 물고기·글씨·게이지는 이 위에 그려지므로 손대지 않는다.
// 도트 한 칸(0.75)마다 계산하고 열두 단계로 끊어 배경과 같은 결을 지킨다
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform int mode = 0;            // 0 저수지 1 계곡 2 타일 바다 3 균열 해역 4 심해 5 우주 6 침식 지대 7 오류 구역 8 백룸 9 정전 구역 10 해구 11 태고의 바다 12 멈춘 미래
uniform vec2 size = vec2(270.0, 660.0);
uniform float water = 336.0;
uniform vec2 center = vec2(135.0, 400.0);      // 싸움터가 번져 나가고 걷히는 자리
uniform float grow = 0.0;         // 여기까지 싸움터
uniform float heal = -40.0;       // 여기까지 원래대로
uniform float dark = 0.0;         // 등장 직전의 어둠
uniform float rage = 0.0;
uniform float time = 0.0;
uniform float lamp = 1.0;
uniform vec2 boss = vec2(200.0, 480.0);
uniform vec2 hub = vec2(185.0, 130.0);
uniform vec3 air_a; uniform vec3 air_b; uniform vec3 air_c;
uniform vec3 sea_a; uniform vec3 sea_b; uniform vec3 sea_c;
uniform vec3 rim;
uniform float wash = 0.85;
uniform vec4 flash = vec4(0.0);
varying vec2 place;
void vertex() { place = VERTEX; }
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 look(vec2 base, vec2 here, vec2 at) { return texture(scene, base + (clamp(at, vec2(0.5), size - 0.5) - here) / size).rgb; }
void fragment() {
	vec2 cell = floor(place / 0.75), p = (cell + 0.5) * 0.75;
	float far = length((p - center) * vec2(1.0, 0.86)), rough = (rnd(floor(cell / 7.0)) - 0.5) * 34.0;
	float inside = grow - far + rough, healed = heal - far + rough, d = dots(cell);
	bool wet = p.y > water;
	vec3 c;
	if (inside < 0.0 || healed > 0.0) {
		c = texture(scene, SCREEN_UV).rgb;
		if (dark > 0.0) { float s = dot(c, vec3(0.30, 0.55, 0.15));c = mix(c, vec3(s) * vec3(0.20, 0.24, 0.36), floor(dark * 8.0 + d) / 8.0 * 0.88); }
	} else {
		vec2 q = p;float ink = 1.0;float void_box = 0.0;
		if (mode == 0 && wet) { q.x += sin(p.y * 0.10 + time * 3.2) * (1.6 + rage); }
		if (mode == 1) { q.x += sin(p.y * 0.16 - time * 5.0) * (0.8 + 0.5 * rage); }
		if (mode == 2) { q.x += sin(p.y * 0.07 + time * 1.7) * 2.2; }
		if (mode == 3 && wet) { q.x += sin(p.y * 0.13 + time * 6.0) * (1.4 + rage); }
		if (mode == 5) {
			vec2 v = q - hub;float r = max(length(v), 1.0);float pull = (34.0 + 9.0 * rage) / r;float a = pull * pull * 1.1;
			if (!wet) { v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v;q = hub + v * (1.0 - min(0.95, pull * pull * 0.55)); }
			else { q.x += sin(p.y * 0.09 - time * 2.6) * (1.2 + rage); }
		}
		if (mode == 10) { q += normalize(p - boss + 0.01) * sin(length(p - boss) * 0.085 - time * 4.2) * (1.6 + rage) * (wet ? 1.0 : 0.4); }      // 짓누르는 물결
		if (mode == 11) { q.x += sin(p.y * 0.21 - time * 6.0) * (0.9 + 0.5 * rage) * (wet ? 0.7 : 1.0); }      // 열기에 일렁인다
		if (mode == 12) { float beat = fract(time * (0.9 + 0.5 * rage));float band = floor(p.y / 13.5);if (beat < 0.22) { q.x += (rnd(vec2(band, floor(time * 22.0))) - 0.5) * (9.0 + 7.0 * rage); } }      // 시간이 튈 때마다 층이 어긋난다
		if (mode == 6) {
			vec2 t = floor(p / 21.0);float beat = floor(time * 1.3 + rnd(t) * 5.0);float n = rnd(t + beat * 0.37);
			if (n < 0.16 + 0.09 * rage && !(p.x < size.x * 0.46 && p.y > water - 110.0 && p.y < water)) {
				q += floor((vec2(rnd(t + 3.0 + beat), rnd(t + 7.0 + beat)) - 0.5) * vec2(150.0, 110.0) / 21.0) * 21.0;ink = n < 0.05 + 0.03 * rage ? 0.0 : 1.12;
				vec2 f = fract(p / 21.0);void_box = max(step(f.x, 0.045), step(f.y, 0.045));
			}
		}
		if (mode == 7) {
			float band = floor(p.y / 9.0), beat = floor(time * 9.0);float n = rnd(vec2(band, beat));
			if (n < 0.05 + 0.035 * rage) { q.x += (rnd(vec2(band, beat + 4.0)) - 0.5) * 90.0; }
		}
		c = look(SCREEN_UV, place, q);
		if (mode == 7) { float s = 2.25 + 1.5 * rage;c.r = look(SCREEN_UV, place, q + vec2(s, 0.0)).r;c.b = look(SCREEN_UV, place, q - vec2(s, 0.0)).b; }
		if (mode == 2 && p.y > water + 18.0) {      // 물속이 통째로 모자이크 타일이 된다
			vec2 t = floor(p / 13.5);vec2 mid = (t + 0.5) * 13.5;
			if (rnd(t + 2.0) < smoothstep(water + 18.0, water + 120.0, mid.y) * (0.72 + 0.14 * rage)) {
				c = mix(c, look(SCREEN_UV, place, mid), 0.8);vec2 f = fract(p / 13.5);float wave = abs(length(mid - boss) - mod(time * 74.0, 300.0));
				c *= 0.90 + 0.28 * rnd(t);c += vec3(0.16, 0.34, 0.32) * (1.0 - smoothstep(0.0, 22.0, wave)) * (0.5 + 0.5 * rage);
				if (f.x < 0.07 || f.y < 0.07) { c *= 0.45; } else if (f.x < 0.14 || f.y < 0.14) { c += 0.07; }
			}
		}
		float l = dot(c, vec3(0.30, 0.55, 0.15));l = floor(clamp(l, 0.0, 1.0) * 12.0 + d) / 12.0;
		vec3 a0 = wet ? sea_a : air_a, a1 = wet ? sea_b : air_b, a2 = wet ? sea_c : air_c;
		vec3 g = l < 0.5 ? mix(a0, a1, l * 2.0) : mix(a1, a2, l * 2.0 - 1.0);
		c = mix(c, g, wash);
		if (mode == 6) { c *= ink;c += vec3(0.30, 0.75, 0.72) * void_box * 0.8; }
		if (mode == 0 || mode == 3 || mode == 5) {      // 물살
			float s = sin(p.y * 0.19 + sin(p.x * 0.035 + time * (mode == 3 ? 4.0 : 1.4)) * 2.4 - time * (mode == 5 ? 1.6 : 3.4));
			if (wet && s > 0.955 - 0.02 * rage && rnd(vec2(floor(p.x / 26.0) + floor(time * 3.0), floor(p.y / 12.0))) > 0.52) { c = mix(c, a2, 0.42); }
		}
		if (mode == 4 || mode == 9) {      // 불이 나갔다. 비상등과 주인의 등불만 남는다
			float alarm = pow(max(0.0, sin(time * (2.4 + rage))), 2.0);float near = length((p - boss) * vec2(1.0, 1.15));
			float glow = pow(max(0.0, 1.0 - near / (128.0 + 14.0 * sin(time * 3.0))), 1.3);float seat = wet ? 0.0 : pow(max(0.0, 1.0 - length(p - vec2(62.0, water - 78.0)) / 92.0), 1.2);
			float light = floor(clamp(max(glow, seat), 0.0, 1.0) * 9.0 + d) / 9.0;
			c = c * (0.16 + 1.25 * light) + (mode == 9 ? rim * 0.34 : vec3(0.20, 0.30, 0.08)) * glow * 0.5;
			if (!wet) { c += (mode == 9 ? vec3(0.02, 0.10, 0.08) : vec3(0.62, 0.05, 0.04)) * floor(alarm * (0.35 + 0.65 * l) * 6.0 + d) / 6.0; }
		}
		if (mode == 7) { c *= 0.86 + 0.14 * step(1.0, mod(cell.y, 3.0));if (rnd(floor(p / vec2(33.0, 15.0)) + floor(time * 2.2)) < 0.035 + 0.03 * rage) { c = 1.0 - c; } }
		if (mode == 8) { c *= lamp; }
		if (mode == 11) {      // 바닥에서 용암 빛이 올라오고 주인 둘레가 달아오른다
			float low = smoothstep(size.y - 190.0, size.y, p.y) * (0.62 + 0.20 * sin(time * 2.1));float near = pow(max(0.0, 1.0 - length((p - boss) * vec2(1.0, 1.2)) / 130.0), 1.4);
			c += vec3(0.62, 0.20, 0.03) * floor(clamp(low + (wet ? near * 0.55 : 0.0), 0.0, 1.0) * 7.0 + d) / 7.0;
		}
		if (mode == 12) {      // 박자 사이사이 멈춘 동안은 색이 빠지고, 시계 테두리 안만 살아 있다
			float beat = fract(time * (0.9 + 0.5 * rage));float hold = smoothstep(0.30, 0.42, beat) * (1.0 - smoothstep(0.90, 1.0, beat));float outside = smoothstep(120.0, 126.0, length(p - boss));
			c = mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))) * vec3(0.86, 0.96, 1.14), floor(hold * outside * (0.62 + 0.14 * rage) * 7.0 + d) / 7.0);
		}
		vec2 e = abs(p / size - 0.5) * 2.0;float v = max(pow(e.x, 3.0) * 0.62, pow(e.y, 4.0) * 0.9);
		c *= 1.0 - floor(clamp(v, 0.0, 1.0) * 7.0 + d) / 7.0 * (0.58 + 0.12 * rage);
		if (wet && mode != 4 && mode != 9) { c *= 1.0 - 0.34 * smoothstep(water, size.y, p.y); }
		if (inside < 6.0 || healed > -5.0) { c = mix(c, rim, 0.85); }
	}
	float hit = flash.a * (wet && flash.a < 0.3 ? 0.25 : 1.0);      // 번개는 하늘만 밝힌다. 물속 싸움을 가리지 않는다
	c = mix(c, flash.rgb, floor(hit * 12.0 + d * step(0.01, hit)) / 12.0);
	COLOR = vec4(c, 1.0);
}
