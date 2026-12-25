shader_type canvas_item;
// 시계 시점 바닥. 처음엔 줄눈에서 물이 배어 나오고(seep), 이어서 물살이 밀려든다(wave·foam: paint/flood.c가 계산한 물의 움직임).
// 물결 기울기로 타일이 휘어 보이고, 천장 등이 일렁이며 비치고, 부딪히는 곳에 거품이 인다
uniform sampler2D seep : filter_nearest;
uniform sampler2D wave : filter_linear;      // 빨강·초록=기울기, 파랑=깊이
uniform sampler2D foam : filter_linear;
uniform float grow = 0.;
uniform float wt = -1.;                       // 물살이 밀려온 뒤 지난 시간
uniform float bright = 1.;
uniform float tm = 0.;
uniform float drain = 0.;                     // 3컷에서 바닥이 깨질 때 발밑 구멍으로 빨려 드는 정도(0~1)
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
// 가로로 n칸마다 되풀이되는 얼룩(둥글게 감아도 이음새가 없다)
float nzr(vec2 p, float n){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); float a = mod(i.x, n), b = mod(i.x + 1., n); return mix(mix(h1(vec2(a, i.y)), h1(vec2(b, i.y)), f.x), mix(h1(vec2(a, i.y + 1.)), h1(vec2(b, i.y + 1.)), f.x), f.y); }
// 떠다니는 점들 사이의 경계까지 거리
float net(vec2 p, float t){
	vec2 i = floor(p), f = fract(p); float a = 9., b = 9.;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = .5 + .40 * sin(t + 6.2831 * h2(i + g)); float d = length(g + o - f);
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	return b - a;
}
vec2 rim(vec2 p){ return vec2(359., 639.) - abs(vec2(359., 639.) - abs(p)); }      // 화면 밖은 거울처럼 이어 붙인다
vec2 cell(vec2 px, float fr){ return (vec2(mod(fr, 10.), floor(fr / 10.)) * vec2(90., 160.) + clamp(px / 4., vec2(.5), vec2(89.5, 159.5))) / vec2(900., 1760.); }
void vertex(){ VERTEX = UV * vec2(384., 664.) - 12.; }      // 화면이 흔들려도 가장자리가 비지 않게 넉넉히
void fragment(){
	vec2 size = vec2(360., 640.); vec2 px = floor(UV * vec2(384., 664.)) - 12.; float q = floor(tm * 24.) / 24.;
	float dz = (B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] + .5) / 16.;
	vec2 uv = (rim(px) + .5) / size; vec3 dry = texture(TEXTURE, uv).rgb, col = dry;
	float fr = clamp(floor(wt * 30. + .5), 0., 109.); vec4 w = wt >= 0. ? vec4(texture(wave, cell(px, fr)).rgb, texture(foam, cell(px, fr)).r) : vec4(.5, .5, 0., 0.);
	float d = w.b * 3., fo = w.a * 1.27 * mix(.42, 1., smoothstep(40., 250., px.y)), rag = .035 + .10 * nz(px * .22 + vec2(q * 3., -q * 2.));
	vec2 hv = px - vec2(180., 400.); float hr = length(hv) + .01, sk = 0.; hv /= hr;
	if (drain > 0.) {      // 물이 얕아지며 구멍 쪽으로 감겨 빨려 든다
		d *= 1. - drain * mix(.90, .60, smoothstep(30., 330., hr)); fo *= 1. - drain;
		float an = atan(hv.y, hv.x) / 6.28319 + .5 + .035 * log(hr + 10.), ln = log(hr + 14.) * 3. + tm * 13.;
		sk = mix(nzr(vec2(an * 90., ln), 90.), nzr(vec2(an * 300., ln * 1.2 + 5.), 300.), smoothstep(60., 170., hr)) * smoothstep(.0, .55, drain) * (1. - .20 * smoothstep(120., 420., hr));
	}
	if (d > rag) {
		float dp = 1. - exp(-d * .85);
		vec2 s = (w.rg - .5) * 2.;
		vec2 rp = vec2(sin(px.y * .21 + px.x * .06 - q * 9.) + sin(px.y * .11 - px.x * .15 + q * 7.3), cos(px.x * .19 - px.y * .05 + q * 8.1) + cos(px.x * .10 + px.y * .17 - q * 6.4)) * .055 * dp;      // 잔물결
		s += rp;
		vec2 at = rim(px + floor(s * (7. + 9. * dp) + .5)); vec3 b = texture(TEXTURE, (at + .5) / size).rgb;
		col = b * mix(vec3(.80, .97, .99), vec3(.17, .53, .66), dp) + vec3(.0, .05, .09) * dp;
		// 물결의 앞은 어둡고 등은 밝다. 볼록한 마루에 빛이 모인다
		float lp = (texture(wave, cell(px + vec2(5., 0.), fr)).r - texture(wave, cell(px - vec2(5., 0.), fr)).r) + (texture(wave, cell(px + vec2(0., 5.), fr)).g - texture(wave, cell(px - vec2(0., 5.), fr)).g);
		float sh = -s.x * .45 - s.y * .95; sh = sign(sh) * pow(abs(sh), .68); float v = clamp(sh * .72 - lp * 1.9, -.55, .85);
		v = floor(v * 7. + dz) / 7.; col *= 1. + min(v, 0.) * .92; col += vec3(.19, .42, .40) * max(v, 0.); if (v > .62) col = mix(col, vec3(.90, 1., .99), .75);
		// 물결에 밀려 휘는 빛 그물
		vec2 wv = (px - vec2(180., 320.)) * (1500. / (px.y + 1100.)) / 46. + s * .55 + vec2(q * .10, q * .28); wv += .20 * sin(wv.yx * 2.7 + vec2(q * 1.7, -q * 1.5)) + hv * drain * drain * 3.;
		float n = net(wv, q * 2.2), m = net(wv * 1.7 + 7.3, -q * 1.9 + 2.);
		float c = max(1. - smoothstep(.0, .20, n), .55 * (1. - smoothstep(.0, .13, m))); c = floor(c * 3. + dz * .95) / 3.; col += vec3(.27, .50, .46) * c * (.10 + .50 * dp) * (1. - .5 * min(fo, 1.));
		// 물마루에서 반짝이는 빛
		vec2 gc = floor(px / 24.); float gh = h1(gc + floor(q * 5.) * 1.7); vec2 gd = abs(px - (gc * 24. + 4. + floor(vec2(h1(gc + 2.3 + floor(q * 5.)), h1(gc + 5.1 + floor(q * 5.))) * 16.)));
		if (gh > .90 && d > .3) { float g = gh > .965 ? 3. : 2.; if ((gd.x < .5 && gd.y < g) || (gd.y < .5 && gd.x < g)) col = vec3(.96, 1., 1.); }
		// 거품: 물살이 부딪힌 자리와 맨 앞 끝
		float lead = (1. - smoothstep(.06, .34, d)) * smoothstep(1.5, .9, wt); float bub = net(px / 6.5 + s * 1.4 + vec2(0., -q * .8), q * 2.6);
		float k = max(fo * 1.05, lead * 1.15) - bub * 1.15 - .10; if (k > .0) col = mix(vec3(.62, .88, .92), vec3(.96, 1., .99), step(dz * .34, k));
	} else {
		// 물이 닿기 직전: 줄눈에서 배어 나온 물막과 다가오는 물살의 그늘
		float T = texture(seep, uv).r + sin(px.x * .09 + px.y * .05 + tm * 5.) * .012;
		if (grow > 0. && T < grow) {
			float n = net(px / 40. + vec2(0., q * .4), q * 2.); vec2 o2 = vec2(sin(px.y * .16 + q * 8.), cos(px.x * .15 + q * 7.)) * 1.4; col = texture(TEXTURE, (rim(px + floor(o2 + .5)) + .5) / size).rgb * vec3(.70, .93, .97);
			col += vec3(.26, .46, .42) * floor((1. - smoothstep(0., .16, n)) * 2. + dz * .9) / 2.; if (grow - T < .028) col = mix(col, vec3(.90, 1., .99), .8);
		} else if (grow > 0. && T < grow + .03) col *= .80;
		if (wt >= 0.) { float a = texture(wave, cell(px - vec2(4., 13.), fr)).b * 3.; if (a > .06) col *= .72; }
		if (drain > 0.) col *= vec3(.80, .95, .97);      // 물이 빠진 자리는 젖어 있다
	}
	if (sk > .60 + dz * .06) col = mix(col, sk > .74 ? vec3(.95, 1., .99) : vec3(.55, .88, .93), .85);
	COLOR = vec4(col * bright, 1.);
}
