shader_type canvas_item;
// 바닥이 꺼진 뒤 아래로 떨어지며 보이는 것: 구멍 뚫린 아래층들이 차례로 솟아올라 스쳐 지나가고, 맨 밑은 빛나는 허공.
// y=떨어진 거리(눈에서 처음 바닥까지가 1), 층마다 자기 깊이 Z에 있어 가까워질수록 커진다
uniform float y = 0.;
uniform float roll = 0.;
uniform vec2 vp = vec2(180., 400.);
uniform float tm = 0.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
const float Z[4] = float[](3.6, 7.6, 12.6, 18.6);
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
float fb(vec2 p){ return nz(p) * .53 + nz(p * 2.03 + 7.1) * .29 + nz(p * 4.1 + 3.3) * .18; }
// 부서진 구멍의 가장자리(삐죽삐죽한 여러 모)
float hole(float a, float s){
	float k = a / 6.28319 * 13., i = floor(k), f = fract(k); return 70. + 58. * mix(h1(vec2(mod(i, 13.), s)), h1(vec2(mod(i + 1., 13.), s)), f) + 6. * (h1(vec2(floor(a * 21.), s)) - .5);
}
vec3 maze(vec2 q){      // 누런 복도 층: 카펫과 칸막이벽
	vec3 c = mix(vec3(.60, .50, .29), vec3(.47, .38, .21), nz(q / 38.)) * (.92 + .16 * h1(floor(q / 2.)));
	vec2 g = q / 104., i = floor(g), f = (g - i) * 104.; float w = 9.;
	bool a = f.x < w && h1(i) > .38, b = f.y < w && h1(i + 41.) > .42; bool sa = f.x < w + 13. && h1(i) > .38, sb = f.y < w + 13. && h1(i + 41.) > .42;
	if (a || b) return vec3(.93, .83, .46) * (((a && f.x > w - 3.) || (b && f.y > w - 3.)) ? .66 : 1.);
	if (sa || sb) c *= .62; return c;
}
vec3 pool(vec2 q){      // 타일 층
	vec2 f = abs(fract(q / 25.) - .5) * 25.; float e = 12.5 - max(f.x, f.y); vec3 c = vec3(.70, .90, .85) * (.86 + .18 * h1(floor(q / 25.))); if (e < 1.3) return vec3(.25, .46, .47);
	if (nz(q / 90. + 3.) > .56) c = vec3(.16, .55, .70) + .22 * step(.62, nz(q / 12. + tm * 2.)); return c;
}
vec3 garage(vec2 q){    // 주차장 층
	vec3 c = vec3(.37, .38, .42) * (.80 + .36 * fb(q / 30.)); vec2 m = mod(q + vec2(0., 60.), vec2(86., 260.));
	if ((abs(m.x - 43.) < 3.2 && m.y < 150.) || (m.y > 150. && m.y < 156.)) c = vec3(.96, .78, .22) * (.75 + .25 * step(.3, h1(floor(q / 5.)))); return c;
}
vec3 rift(vec2 q){      // 차원 층: 어두운 보라 판 사이로 빛이 샌다
	vec2 g = q / 44.; g.x += .5 * mod(floor(g.y), 2.); vec2 f = abs(fract(g) - .5) * 44.; float e = 22. - max(f.x, f.y); vec3 c = mix(vec3(.15, .09, .33), vec3(.24, .14, .50), h1(floor(g))); float on = step(.42, h1(floor(g) + 5.)); return e < 1.6 ? mix(vec3(.16, .13, .40), vec3(.45, .92, 1.), on) : (e < 4. ? mix(c, vec3(.24, .36, .80), on * .8) : c);
}
void fragment(){
	vec2 px = floor(FRAGCOORD.xy); float dz = (B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] + .5) / 16.;
	vec2 p = px - vp; float ca = cos(roll), sa = sin(roll); p = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);
	float d = length(p), ang = atan(p.y, p.x) + 3.14159; vec3 fog = vec3(.035, .04, .13), col; bool hit = false;
	for (int i = 0; i < 4; i++) {
		float rel = Z[i] - y; if (rel < .05) continue;
		float tw = float(i) * 1.9; vec2 q = vec2(p.x * cos(tw) - p.y * sin(tw), p.x * sin(tw) + p.y * cos(tw)); float a = atan(q.y, q.x) + 3.14159, H = hole(a, float(i) + 3.); float r = d * rel, r2 = d * (rel + .26);
		float lit = exp(-rel * .20) * 1.12 * (h1(vec2(floor(tm * 16.), float(i))) > .12 ? 1. : .62);
		if (r > H) {
			vec2 u = q * rel; col = i == 0 ? maze(u) : i == 1 ? pool(u) : i == 2 ? garage(u) : rift(u);
			float e = r - H; if (e < 5.) col = mix(col, vec3(.86, .84, .80), .75); else if (e < 34. && nz(vec2(a * 15., float(i))) > .78 && fract(a * 7.) < .5) col *= .5;      // 깨진 단면과 금
			col = mix(fog, col, clamp(lit, 0., 1.)); hit = true; break;
		}
		if (r2 > H) {      // 바닥판의 두께
			float f = (H - r) / max(r2 - r, .001); col = mix(vec3(.60, .56, .52), vec3(.20, .18, .22), f) * (.80 + .4 * h1(vec2(floor(a * 60.), float(i)))); if (h1(vec2(floor(a * 34.), float(i) + 9.)) > .86 && abs(f - .4) < .18) col = vec3(.70, .36, .20);
			col = mix(fog, col, clamp(lit, 0., 1.)); hit = true; break;
		}
	}
	if (!hit) {        // 밑바닥 없는 허공: 가운데에서 빛이 커지며 다가온다
		float s = fb(vec2(ang * 5.5, log(d + 6.) * 2.6 - tm * 5.)); float g = exp(-d / (16. + y * 4.6)); float wisp = smoothstep(.50, .74, s);
		col = fog + vec3(.12, .10, .34) * smoothstep(.36, .7, s) + vec3(.16, .56, .72) * wisp * .7 + vec3(1., .86, .62) * g * 1.05 + vec3(.40, .30, .80) * exp(-d / (50. + y * 9.)) * .8;
		vec2 c = vec2(floor(ang * 120.), floor(log(d + 4.) * 6. - tm * 17.)); if (h1(c) > .972) col += vec3(.45, .70, .85);
	}
	col = floor(clamp(col, 0., 1.) * 13. + dz) / 13.;
	COLOR = vec4(col, 1.);
}
