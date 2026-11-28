shader_type canvas_item;
render_mode unshaded;
// 하늘 차원 균열: 톱날 찢김 + 성운 내부 + 가장자리 발광 + 보라 안개 + 부유 파편. 좌표는 절반 해상도 격자(2배 확대).
uniform float elapsed = 0.0;
varying vec2 lp;
void vertex(){ lp = VERTEX; }
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p){ return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.3 + vnoise(p * 4.3 + 3.0) * 0.15; }
// 찢김 하나: 시작점 o, 방향 a(라디안), 길이 len, 최대 반폭 w. x=중심선과의 부호 거리, y=반폭, z=길이 방향 위치
vec3 rift(vec2 p, vec2 o, float a, float len, float w, float seed){
	vec2 d = vec2(cos(a), sin(a));
	vec2 q = p - o;
	float u = dot(q, d);
	float v = dot(q, vec2(-d.y, d.x));
	float tt = clamp(u / len, 0.0, 1.0);
	float taper = pow(sin(tt * 3.14159), 0.7);
	float warp = (fbm(vec2(u * 0.035 + seed, seed)) - 0.5) * 26.0;
	float tooth = (abs(fract(u * 0.07 + seed) - 0.5) - 0.25) * 9.0;
	float half_w = w * taper * (0.35 + 1.1 * fbm(vec2(u * 0.05 + seed * 3.0, 2.0))) + tooth * taper;
	return vec3(v + warp, half_w, tt);
}
void fragment(){
	vec2 p = floor(lp);
	float t = elapsed;
	vec3 r1 = rift(p, vec2(-30.0, 300.0), -0.46, 640.0, 26.0, 1.3);
	vec3 r2 = rift(p, vec2(-30.0, 430.0), -0.36, 600.0, 15.0, 5.7);
	float in1 = r1.y - abs(r1.x);
	float in2 = r2.y - abs(r2.x);
	float inside = max(in1, in2);
	float edge_d = abs(inside);

	// 보라 안개: 균열 둘레에서 노을 하늘로 부드럽게 이어짐
	float haze_d = min(abs(r1.x) - r1.y, abs(r2.x) - r2.y);
	float haze = exp(-max(haze_d, 0.0) / 34.0) * 0.38 * (0.75 + 0.25 * sin(t * 0.5 + p.x * 0.02));
	vec3 haze_col = vec3(0.16, 0.05, 0.38);

	// 내부 성운 + 별
	vec2 np = p * 0.022 + vec2(t * 0.012, -t * 0.008);
	float n1 = fbm(np * 2.0);
	float n2 = fbm(np * 3.3 + 9.0);
	vec3 neb = mix(vec3(0.015, 0.01, 0.09), vec3(0.28, 0.08, 0.62), smoothstep(0.3, 0.75, n1));
	neb = mix(neb, vec3(0.05, 0.62, 0.9), smoothstep(0.5, 0.85, n2) * 0.8);
	neb = mix(neb, vec3(1.0, 0.35, 0.8), pow(smoothstep(0.62, 0.95, n1 * n2 * 1.6), 2.0) * 0.55);
	vec2 sc = floor(p * 0.5);
	float sh = hash(sc);
	float star = step(0.955, sh) * (0.5 + 0.5 * sin(t * (1.0 + sh * 3.0) + sh * 50.0));
	neb += vec3(0.8, 0.9, 1.0) * star;
	neb *= 0.55 + 0.45 * smoothstep(0.0, 9.0, inside);

	// 가장자리 발광: 핫핑크 코어 + 시안 얇은 선 + 바깥 보라 번짐
	float pulse = 0.82 + 0.18 * sin(t * 1.3 + p.x * 0.05 + p.y * 0.03);
	float hot = smoothstep(2.4, 0.0, edge_d);
	float cy = smoothstep(1.2, 0.0, edge_d);
	float outer = exp(-edge_d / 7.0) * 0.55;

	// 부유 파편: 균열 근처에서 천천히 떠오르는 작은 조각
	float shard = 0.0;
	vec2 g = p / 46.0 + vec2(0.0, t * 0.012);
	vec2 gc = floor(g);
	float gh = hash(gc + 17.0);
	if (gh > 0.55) {
		vec2 c = (gc + vec2(0.2 + 0.6 * hash(gc + 3.0), 0.2 + 0.6 * hash(gc + 8.0))) * 46.0;
		c += vec2(sin(t * 0.4 + gh * 20.0) * 3.0, cos(t * 0.33 + gh * 9.0) * 3.0);
		c.y -= t * 0.55 * 46.0 * 0.012 * 46.0 / 46.0;
		float near_d = min(abs(r1.x) - r1.y, abs(r2.x) - r2.y);
		vec2 dd = abs(p - c);
		float sz = 1.0 + floor(gh * 3.0);
		shard = step(dd.x + dd.y, sz + 0.5) * step(near_d, 70.0) * step(-30.0, near_d);
	}

	vec3 col = haze_col;
	float a = haze;
	if (inside > 0.0){ col = neb; a = 1.0; }
	vec3 glow = mix(vec3(0.62, 0.14, 0.95), vec3(1.0, 0.4, 0.92), hot);
	glow = mix(glow, vec3(0.7, 1.0, 1.0), cy);
	float ga = clamp(outer + hot * 0.9 + cy, 0.0, 1.0) * pulse;
	col = mix(col, glow, ga);
	a = max(a, ga);
	col = mix(col, vec3(0.75, 0.95, 1.0), shard);
	a = max(a, shard * 0.9);
	COLOR = vec4(col, a);
}
