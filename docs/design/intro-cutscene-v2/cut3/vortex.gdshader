shader_type canvas_item;
// 차원의 소용돌이: 여러 겹의 나선 띠가 안으로 감겨 든다. 남색 바탕에 하늘색·보라·크림색 띠, 가운데는 따뜻한 빛
uniform float tm = 0.;
uniform vec2 at = vec2(180., 308.);
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
float fb(vec2 p){ return nz(p) * .53 + nz(p * 2.03 + 7.1) * .29 + nz(p * 4.1 + 3.3) * .18; }
const vec3 RB[7] = vec3[](vec3(.035,.035,.13), vec3(.07,.075,.26), vec3(.12,.16,.46), vec3(.13,.36,.72), vec3(.17,.64,.90), vec3(.42,.90,.97), vec3(.93,1.,1.));
const vec3 RV[7] = vec3[](vec3(.045,.03,.13), vec3(.10,.06,.27), vec3(.20,.12,.44), vec3(.34,.22,.64), vec3(.50,.36,.80), vec3(.72,.60,.94), vec3(.97,.93,1.));
const vec3 RW[7] = vec3[](vec3(.10,.05,.14), vec3(.24,.12,.24), vec3(.45,.25,.31), vec3(.69,.44,.38), vec3(.90,.68,.47), vec3(1.,.87,.64), vec3(1.,.98,.88));
void fragment(){
	vec2 px = floor(UV * vec2(360., 640.)) + .5; float q = floor(tm * 20.) / 20.;
	float dz = (B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] + .5) / 16.;
	vec2 p = (px - at) * vec2(1., .88); float r = length(p) + .001, a = atan(p.y, p.x), l = log(r);
	float s = a + 2.15 * l;                                    // 나선을 편 좌표
	float turn = q * 1.9;
	// 나선 방향으로 길게 늘어난 결. 각도는 정수 배로만 써서 이음매가 없다
	float n = 0., m = 0.;
	n += sin(2. * s + turn * 2. + .9 * sin(l * 2.1 - q * 1.1)) * .55;
	n += sin(5. * s + turn * 5. * .8 + 1.7 * sin(l * 1.4 + 2.)) * .34;
	n += sin(11. * s + turn * 9. + 2.6 * sin(l * 2.7 + .6)) * .20;
	m += sin(3. * s + turn * 3.3 + 2.2 * sin(l * 1.1 + 4.)) * .6 + sin(7. * s + turn * 6.1 + 1.3) * .35;
	float line = smoothstep(.84, 1., sin(17. * s + turn * 14. + 3.1 * sin(l * 2.3))) * smoothstep(-.2, .6, m);
	line = max(line, .6 * smoothstep(.93, 1., sin(31. * s + turn * 22. + 4.3 * sin(l * 1.9 + 1.))) * smoothstep(.1, .8, -m));
	float core = exp(-r / 34.), glow = exp(-r / 95.);
	float v = .33 + n * .31 + line * .40 + glow * .30 + core * .75 - smoothstep(190., 420., r) * .16;
	int i = int(clamp(floor(clamp(v, 0., 1.) * 6.3 + (dz - .5) * .8 + .5), 0., 6.));
	float warm = clamp(smoothstep(.30, .55, sin(1. * s + turn + 1.1 * sin(l * 1.7)) * .5 + m * .28) * .9 * smoothstep(20., 90., r) + core * 2.2 + glow * .55, 0., 1.);
	float vio = smoothstep(-.10, .35, -m);
	vec3 c = mix(RB[i], RV[i], step(dz, vio * .9)); c = mix(c, RW[i], step(dz, warm));
	// 빨려 드는 별가루
	vec2 g = vec2(floor((s + turn * .9) * 16. / 6.28318 * 3.), floor((l + q * .9) * 9.)); float h = h1(vec2(mod(g.x, 48.), g.y));
	if (h > .93 && fract((l + q * .9) * 9.) < .22 && fract((s + turn * .9) * 16. / 6.28318 * 3.) < .30 && r > 30.) c = mix(c, vec3(1.), .85);
	COLOR = vec4(c, 1.);
}
