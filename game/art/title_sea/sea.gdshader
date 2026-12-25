shader_type canvas_item;
// 폭풍 치는 바다. 물마루가 뾰족한 물결 네 겹을 도트마다 계산한다. 0~2는 배 뒤, 3은 배 앞(그 아래로 물속이 이어진다)
uniform vec2 size = vec2(360.0, 160.0);
uniform float level = 80.0;      // 이 그림 안에서 물낯의 높이
uniform float time = 0.0;
uniform float rough = 1.0;
uniform float flash = 0.0;
uniform float bolt = 180.0;
uniform float calm = 0.0;
uniform float lamp = 140.0;
uniform float glim = 1.0;
uniform int first = 0;
uniform int last = 2;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
// title_storm.gd의 wave_y와 같은 식이어야 배가 물결을 탄다. 물마루는 바람이 부는 왼쪽으로 가파르게 기운다
float peak(float a) { return 1.0 - 2.0 * pow(abs(sin(3.14159 * pow(fract(a / 6.28318), 1.45))), 0.80); }
float turn(float x, int k) { float f = float(k); return (x + time * mix(9.0, 32.0, f / 3.0)) * 6.28318 / mix(58.0, 150.0, f / 3.0) + f * 2.1; }
float lift(float x, int k) {
	float f = float(k), a = turn(x, k);
	float g = 1.0 + 0.34 * sin(x * 0.012 + time * 0.31 + f * 1.7);
	return mix(4.6, 14.0, f / 3.0) * rough * g * (0.66 * peak(a) + 0.22 * peak(a * 1.83 + time * 0.8 + 1.7) + 0.12 * sin(a * 4.7 - time * 2.1));
}
float surf(float x, int k) { return level + mix(-19.0, 7.0, float(k) / 3.0) - lift(x, k); }
vec3 ramp(float v, float f) {      // 네 톤 + 물거품. 뒤 겹일수록 옅고 푸르다
	vec3 c = vec3(0.012, 0.050, 0.085);
	c = mix(c, vec3(0.020, 0.100, 0.150), step(0.22, v));
	c = mix(c, vec3(0.035, 0.175, 0.230), step(0.42, v));
	c = mix(c, vec3(0.085, 0.310, 0.360), step(0.62, v));
	c = mix(c, vec3(0.300, 0.590, 0.610), step(0.82, v));
	return mix(mix(c, vec3(0.045, 0.095, 0.140), 0.55), c, f);
}
void fragment() {
	vec2 p = floor(UV * size);
	float b = dots(p);
	if (last < 3 && p.y > surf(p.x, 3) + 9.0) { discard; }      // 배 앞 물결이 시작되는 데까지만
	vec4 o = vec4(0.0);
	for (int k = last; k >= first; k--) {
		if (o.a > 0.5) { break; }
		float f = float(k) / 3.0, s = surf(p.x, k), d = p.y - floor(s);
		float up = clamp(lift(p.x, k) / (mix(4.6, 14.0, f) * 1.25), 0.0, 1.0);      // 물마루에 가까울수록 1
		float go = time * mix(9.0, 32.0, f), wide = mix(58.0, 150.0, f);
		float u = fract(turn(p.x, k) / 6.28318), dx = (u < 0.5 ? u : u - 1.0) * wide;      // 가장 가까운 물마루까지(왼쪽이 앞)
		float burst = noise(vec2(floor((p.x - dx + go) / 9.0) * 3.7, time * 0.7 + float(k) * 5.0));      // 물마루마다, 때마다 부서지는 세기
		float brk = rough * smoothstep(0.30, 0.62, burst) * (dx < 0.0 ? exp(dx / mix(5.0, 15.0, f)) : exp(-dx / mix(3.0, 8.0, f)));
		if (d < 0.0) {      // 물마루에서 바람에 뜯겨 날리는 물보라, 물낯에 튀는 빗방울
			vec2 w = vec2(p.x + time * mix(40.0, 105.0, f), p.y + p.x * 0.06 + time * 9.0);
			float r = hash(floor(w * vec2(0.5, 1.0)) + float(k) * 71.0);
			float near = max(up * up * 0.5, brk * 1.5) * exp(d / mix(2.5, 7.0, f));
			vec2 drop = vec2(floor(p.x / 13.0), 0.0); float beat = time * 6.5 + hash(drop + float(k) * 9.0) * 11.0;
			drop.y = floor(beat); float ex = p.x - (drop.x * 13.0 + 3.0 + floor(hash(drop + 3.0) * 7.0)), ag = fract(beat);
			float crown = step(0.62, hash(drop + float(k) * 5.0)) * step(abs(abs(ex) - floor(1.0 + ag * 2.6)), 0.4) * step(abs(-d - floor(2.6 - ag * 1.8)), 0.4) * step(0.5, rough);
			if (r > 1.0 - 0.34 * near * rough || crown > 0.5) { o = vec4(mix(vec3(0.30, 0.46, 0.54), vec3(0.78, 0.92, 0.96), f) * (crown > 0.5 ? 0.62 : 0.80) * (0.85 + flash * 0.6), 1.0); }
			continue;
		}
		float thick = k == 3 ? 27.0 + 7.0 * noise(vec2((p.x + go) * 0.05, time * 0.4)) : 400.0;
		if (d > thick - 7.0 + b * 7.0) { continue; }
		float sl = (surf(p.x + 2.0, k) - surf(p.x - 2.0, k)) * 0.25;
		vec2 q = vec2(p.x + go * 0.72, d);
		float streak = noise(vec2(q.x * 0.040 + d * 0.035, d * 0.46 + sl * 2.6 + float(k) * 7.0));      // 물낯을 따라 길게 흐르는 결
		float fine = noise(vec2(q.x * 0.15 - d * 0.10, d * 0.85 + float(k) * 13.0));
		float v = 0.15 + 0.50 * streak + 0.26 * (fine - 0.5) - sl * 0.36 - d * 0.0085 + (b - 0.5) * 0.13;
		vec3 c = ramp(clamp(v, 0.0, 0.80), 0.35 + 0.65 * f);
		float thin = smoothstep(0.30, 0.95, up) * exp(-d / mix(4.0, 11.0, f));      // 얇은 물마루는 빛이 비쳐 옥빛이 된다
		c = mix(c, mix(vec3(0.06, 0.24, 0.27), vec3(0.12, 0.47, 0.45), f), floor(thin * (0.55 + 0.7 * streak) * 4.0 + b) / 4.0 * 0.85);
		// 부서지는 물마루: 앞비탈로 쏟아지는 거품 덩이와 손가락처럼 찢어진 끝, 그 뒤에 그물처럼 남는 거품
		float cap = brk * mix(3.5, 15.0, f) * (0.45 + 0.95 * noise(vec2(q.x * 0.17, time * 1.6 + float(k) * 5.0))) + up * up * mix(0.6, 1.8, f) * rough;
		float web = abs(noise(vec2(q.x * 0.085 + d * 0.05, d * 0.17 - time * 0.55 + float(k) * 3.0)) - 0.5);
		float foam = step(d + (fine - 0.5) * 3.0 + b * 1.2 - 0.4, cap);
		float lace = step(web, 0.022 + 0.030 * brk) * step(d, mix(5.0, 23.0, f) * smoothstep(0.02, 0.6, up + brk) * rough);
		vec3 white = mix(vec3(0.25, 0.40, 0.48), vec3(0.76, 0.91, 0.94), f);
		c = mix(c, mix(c, white, 0.62), lace);
		c = mix(c, white * (0.70 + 0.34 * step(d * 0.8 + b * 2.0, cap * 0.62)), foam);
		if (d < 1.0) { c = mix(mix(c * 1.5 + 0.02, white, 0.22), white, max(foam, smoothstep(0.35, 0.8, up) * 0.75)); }
		if (k == 3 && d > thick - 11.0 && d < thick - 8.5) { c += vec3(0.03, 0.13, 0.15) * (0.5 + 0.5 * streak + calm); }      // 물속에서 올려다본 물낯
		c = mix(c, c * vec3(0.95, 1.25, 1.75) + vec3(0.01, 0.03, 0.07), calm);
		float path = exp(-abs(p.x - 180.0) / (17.0 + 11.0 * f)) * calm * step(0.60, streak * 0.8 + fine * 0.42) * (0.45 + 0.55 * step(0.5, noise(vec2(p.x * 0.4, d + time * 2.6 + float(k) * 4.0))));
		c += vec3(0.42, 0.66, 0.92) * floor(path * 5.0 + b) / 5.0;      // 물낯에 부서지는 달빛
		float g = clamp(flash * (0.45 + 1.1 * exp(-abs(p.x - bolt) / 90.0)), 0.0, 1.3);
		c = mix(c, c * 1.9 + vec3(0.05, 0.11, 0.13) * (0.4 + v), floor(g * 5.0 + b) / 5.0);
		// 배의 등불이 물낯에 부서진다
		float warm = exp(-abs(p.x - lamp) / 24.0) * exp(-d / 13.0) * step(0.46, streak + (fine - 0.5) * 0.5) * f;
		c += vec3(0.62, 0.32, 0.09) * floor(warm * glim * 4.0 + b) / 4.0;
		o = vec4(c, 1.0);
	}
	if (o.a < 0.5 && first == 0) {      // 부서진 물보라가 물 위에 안개처럼 낀다
		float up = level - 17.0 - p.y;
		float mist = noise(vec2(p.x * 0.028 + time * 0.55, p.y * 0.075 - time * 0.05)) * 0.7 + noise(vec2(p.x * 0.085 + time * 1.3, p.y * 0.16)) * 0.3;
		o = vec4(mix(vec3(0.085, 0.150, 0.185), vec3(0.46, 0.60, 0.70), clamp(flash, 0.0, 1.0)), floor(clamp((mist * 1.5 - 0.30) * exp(-max(up, 0.0) / 13.0), 0.0, 1.0) * rough * 5.0 + b) / 5.0 * 0.62);
	}
	COLOR = o;
}
