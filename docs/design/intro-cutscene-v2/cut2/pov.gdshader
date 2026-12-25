shader_type canvas_item;
// 시계 시점 바닥: 줄눈 여기저기서 물이 배어 나와(seep: 물이 닿는 때) 번지고, 깊어질수록 짙은 물빛. 물결 그물은 코드로 일렁인다
uniform sampler2D seep : filter_nearest;
uniform float grow = 0.;
uniform float deep = 0.;
uniform float bright = 1.;
uniform float tm = 0.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// 떠다니는 점들 사이의 경계까지 거리
float net(vec2 p, float t){
	vec2 i = floor(p), f = fract(p); float a = 9., b = 9.;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = .5 + .40 * sin(t + 6.2831 * h2(i + g)); float d = length(g + o - f);
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	return b - a;
}
void fragment(){
	vec2 size = vec2(360., 640.); vec2 px = floor(UV * size); float q = floor(tm * 12.) / 12.;
	float dz = B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] / 16.;
	vec3 col = texture(TEXTURE, UV).rgb;
	float T = texture(seep, UV).r + sin(px.x * .09 + px.y * .05 + tm * 2.) * .010, front = grow * 1.06;
	if (grow > 0. && T < front) {
		float age = clamp((front - T) * 2.6, 0., 1.), dp = mix(age * .42, 1., deep);
		vec2 w = (px - vec2(180., 320.)) * (1500. / (px.y + 1100.));
		vec2 off = vec2(sin(w.y * .085 + q * 2.1) + .6 * sin(w.y * .19 - q * 1.6), cos(w.x * .075 + q * 1.7)) * (.7 + 1.3 * dp);
		vec3 b = texture(TEXTURE, (clamp(px + floor(off + .5), vec2(0.), size - 1.) + .5) / size).rgb;
		col = b * mix(vec3(.74, .95, .97), vec3(.20, .56, .66), dp) + vec3(.0, .045, .075) * dp;
		vec2 wv = w / 50.;
		wv += .20 * sin(wv.yx * 2.7 + vec2(q * .8, -q * .7)) + .10 * sin(wv.yx * 5.9 + vec2(-q * 1.3, q * 1.1));
		float n = net(wv, q * 1.0), m = net(wv * 1.6 + 7.3, -q * .85 + 2.);
		float c = max(1. - smoothstep(.0, .20, n), .50 * (1. - smoothstep(.0, .13, m)));
		c = floor(c * 3. + dz * .95) / 3.;
		col += vec3(.27, .52, .47) * c * (.24 + .50 * dp);
		if (n < .05 && m < .20) col = mix(col, vec3(.93, 1., .98), .7);
		if (grow < .985 && front - T < .030) col = mix(col, vec3(.86, .98, .98), .72);
	} else if (grow > 0. && T < front + .035) col *= .80;
	COLOR = vec4(col * bright, 1.);
}
