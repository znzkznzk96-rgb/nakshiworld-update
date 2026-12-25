shader_type canvas_item;
// 밤 호수: 위쪽 그림(back)을 뒤집어 비추고, 물결로 흩뜨린다. 달 아래에는 반짝이는 달빛 길, 얕은 곳에는 물밑 자갈이 비친다
uniform sampler2D back : filter_nearest, repeat_disable;
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform vec2 size = vec2(360., 700.);     // 이 물판의 크기
uniform vec2 back_size = vec2(360., 300.);
uniform float hz = 300.;                  // back에서 물이 시작되는 줄
uniform vec3 moon = vec3(182., 90., 54.);
uniform float shallow = 9999.;            // 물밑이 비치기 시작하는 줄(물판 기준)
uniform float tm = 0.;
uniform float gain = 1.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float net(vec2 p, float t){
	vec2 i = floor(p), f = fract(p); float a = 9., b = 9.;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float d = length(g + .5 + .4 * sin(t + 6.2831 * h2(i + g)) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
	return b - a;
}
void fragment(){
	vec2 p = floor(UV * size); float d = p.y + 1., q = floor(tm * 10.) / 10.;
	float dz = (B[(int(p.y) & 3) * 4 + (int(p.x) & 3)] + .5) / 16.;
	float yy = 30. * log(1. + d / 13.), xs = (p.x - 180.) / (1. + d / 46.);
	float n1 = nz(vec2(xs * .085 + q * .13, yy - q * .55)), n2 = nz(vec2(xs * .20 - q * .17 + 31., yy * 1.9 + q * .45));
	float w = (n1 - .5) * 1.25 + (n2 - .5) * .75;
	// 비친 그림. 불빛은 세로로 길게 번진다
	float k = smoothstep(0., 300., d);
	vec2 s = vec2(p.x + w * (5. + d * .10), hz - 1. - d * .94 + w * (2. + d * .10));
	vec3 r = texture(back, (floor(s) + .5) / back_size).rgb;
	for (int i = 1; i < 4; i++) { vec3 e = texture(back, (floor(s + vec2(w * float(i) * 2.2, float(i) * (2. + d * .10))) + .5) / back_size).rgb; float hot = clamp((e.r - e.b) * 2.4, 0., 1.); r = max(r, e * hot * (1. - float(i) * .18)); }
	vec3 base = mix(vec3(.088, .178, .375), vec3(.024, .060, .175), k);
	float cap = step(moon.z * 1.7, distance(s, moon.xy));          // 달은 아래에서 따로 그린다
	vec3 col = mix(base, mix(base * 1.25, r * vec3(.66, .76, .98), cap), mix(.82, .34, smoothstep(0., 230., d)));
	col *= 1. + w * mix(.35, .62, k);
	// 달빛 길
	float gw = moon.z * (.26 + d / 250.), dx = (p.x - moon.x + w * (8. + d * .06)) / gw;
	float g = exp(-dx * dx) * smoothstep(-1., 5., d) * (1. - .55 * smoothstep(170., 460., d)) * gain;
	float st = nz(vec2(xs * .30 + 77. + q * .2, yy * 2.6 - q * 1.5)) * .62 + nz(vec2(xs * .75 - q * .5, yy * 4.6 + q * 1.1)) * .38;
	float lv = st - (1.02 - g * .74) + (dz - .5) * .05;
	if (lv > 0.) col = mix(col, lv > .20 ? vec3(.94, .985, 1.) : lv > .10 ? vec3(.72, .85, .97) : vec3(.40, .58, .88), lv > .05 ? 1. : .75);
	else col += vec3(.10, .16, .28) * g * .55;
	// 얕은 물: 자갈 위로 달빛 그물이 일렁인다
	if (p.y > shallow - 90.) {
		float a = clamp((p.y - shallow + 60.) / 150., 0., 1.);
		if (a > dz * .999) {
			vec2 gp = vec2(p.x + floor(w * 5. + .5), p.y - shallow + floor(w * 3. + .5) + 30.);
			vec3 b = texture(ground, (clamp(gp, vec2(0.), vec2(359., 459.)) + .5) / vec2(360., 460.)).rgb;
			b = b * mix(vec3(.30, .46, .80), vec3(.50, .66, .92), a) + vec3(.0, .015, .06);
			vec2 wv = vec2(xs * 1.35, yy * 9.) / 26.; wv += .22 * sin(wv.yx * 2.6 + vec2(q * .7, -q * .6));
			float c = 1. - smoothstep(0., .16, net(wv, q * .8)); c = floor(c * 3. + dz * .9) / 3.;
			b += vec3(.16, .26, .40) * c * .62; if (lv > .02) b = mix(b, vec3(.66, .82, .98), .55);
			col = b;
		}
	}
	col = floor(clamp(col, 0., 1.) * 26. + dz * .92) / 26.;
	COLOR = vec4(col, 1.);
}
