shader_type canvas_item;
// 바닥 아래 드러나는 빛나는 차원의 물: 두 부츠를 감싸는 물결 고리, 흐르는 빛줄기, 떠오르는 별가루. deep이 커지면 깊은 청록·보라로
uniform float tm = 0.;
uniform float deep = 0.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
float fb(vec2 p){ return nz(p) * .53 + nz(p * 2.03 + 7.1) * .29 + nz(p * 4.1 + 3.3) * .18; }
const vec3 R1[8] = vec3[](vec3(.030,.024,.12), vec3(.066,.058,.24), vec3(.125,.13,.43), vec3(.19,.27,.65), vec3(.22,.46,.84), vec3(.27,.71,.92), vec3(.55,.92,.96), vec3(.92,1.,.98));
const vec3 R2[8] = vec3[](vec3(.022,.03,.09), vec3(.05,.045,.19), vec3(.12,.075,.31), vec3(.10,.19,.38), vec3(.08,.35,.45), vec3(.13,.55,.56), vec3(.42,.85,.74), vec3(.90,1.,.93));
const vec3 RV[8] = vec3[](vec3(.05,.02,.13), vec3(.11,.05,.25), vec3(.21,.10,.42), vec3(.34,.18,.62), vec3(.50,.29,.80), vec3(.68,.46,.93), vec3(.85,.73,.99), vec3(1.,.96,1.));
void fragment(){
	vec2 px = floor(FRAGCOORD.xy); float q = floor(tm * 15.) / 15.;
	float dz = (B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] + .5) / 16.;
	float a = length((px - vec2(128., 384.)) * vec2(1., .92)), b = length((px - vec2(238., 396.)) * vec2(1., .92));
	float k = clamp(.5 + .5 * (b - a) / 46., 0., 1.); float d = mix(b, a, k) - 46. * k * (1. - k);      // 두 고리가 부드럽게 만난다
	float w = fb(px / 62. + vec2(q * .18, -q * .22));
	float ring = sin(d * .30 - q * 6.5 + w * 3.2);
	float near = exp(-max(d - 12., 0.) / mix(105., 62., deep));
	float v = mix(.20, .21, deep) + near * mix(.56, .50, deep) + (w - .5) * .34;
	v += (smoothstep(.55, .98, ring) * mix(.30, .34, deep) - smoothstep(-.3, -.95, ring) * .10) * exp(-max(d - 14., 0.) / 120.);
	// 흐르는 빛줄기
	vec2 p = px / vec2(84., 112.); p += .75 * vec2(fb(p * 1.3 + q * .25), fb(p * 1.3 + 9.7 - q * .20));
	float s = abs(fb(p * 1.15 + 3.) - .5); float strand = 1. - smoothstep(.0, .035, s); float haze = 1. - smoothstep(.0, .13, s);
	v += (strand * .17 + haze * .20) * mix(.55, 1., deep) * (1. - near * .6);
	// 위에서 비쳐 드는 옅은 빛기둥
	float beam = smoothstep(.62, .9, nz(vec2(px.x / 34. + px.y * .004, 4.))) * smoothstep(430., 0., px.y) * deep; v += beam * .16;
	v += deep * .20 * smoothstep(420., 0., px.y) - deep * .06 * smoothstep(380., 640., px.y);
	v -= smoothstep(210., 420., length(px - vec2(180., 340.))) * .14;
	float vio = smoothstep(.40, .74, fb(px / 90. + vec2(-q * .10, q * .13) + 21.) + (dz - .5) * .10 + deep * .10 * smoothstep(300., 560., px.y));
	int i = int(clamp(floor(clamp(v, 0., 1.) * 7.2 + (dz - .5) * .85 + .5), 0., 7.));
	vec3 c = mix(mix(R1[i], R2[i], step(dz, deep)), RV[i], step(dz, vio * .85));
	// 별가루
	vec2 g = px + vec2(0., floor(q * 26.)); vec2 cell = floor(g / 13.); float h = h1(cell);
	if (h > .86) { vec2 o = floor(vec2(h1(cell + 3.1), h1(cell + 5.7)) * 11.) + 1.; vec2 e = abs(mod(g, 13.) - o); float tw = step(.35, fract(h * 37. + q * 1.4));
		if (e.x + e.y < (h > .975 ? 2. : 1.) ) c = mix(c, vec3(.82, 1., 1.), .85 * tw); }
	COLOR = vec4(c, 1.);
}
