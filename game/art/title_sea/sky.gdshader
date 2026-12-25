shader_type canvas_item;
// 하늘 바탕. 달밤에서 폭풍으로 바뀌고, 번개가 치면 내리친 자리를 중심으로 구름 뒤까지 환해진다
uniform vec2 size = vec2(360.0, 330.0);
uniform float calm = 0.0;
uniform float flash = 0.0;
uniform vec2 bolt = vec2(180.0, 0.0);
uniform float time = 0.0;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void fragment() {
	vec2 p = floor(UV * size);
	float y = p.y / size.y;
	vec3 storm = mix(vec3(0.016, 0.026, 0.050), vec3(0.055, 0.110, 0.145), smoothstep(0.25, 1.0, y));
	vec3 night = mix(vec3(0.020, 0.055, 0.190), vec3(0.085, 0.235, 0.520), pow(y, 1.3));
	vec3 c = mix(storm, night, calm);
	float near = exp(-length((p - bolt) * vec2(1.0, 0.55)) / 95.0);
	c += (vec3(0.30, 0.46, 0.62) * (0.35 + 0.65 * y) + vec3(0.42, 0.58, 0.80) * near) * flash;
	// 멀리 드리운 비구름과, 바람에 비스듬히 쏟아지는 빗줄기 장막
	float bank = noise(vec2(p.x * 0.016 + time * 0.04, p.y * 0.050)) * 0.6 + noise(vec2(p.x * 0.045 + time * 0.09, p.y * 0.110)) * 0.4;
	float sheet = noise(vec2((p.x + p.y * 0.34) * 0.050 + time * 0.22, p.y * 0.004)) * 0.6 + noise(vec2((p.x + p.y * 0.34) * 0.17 + time * 0.5, p.y * 0.006)) * 0.4;
	c *= 1.0 + (1.0 - calm) * ((smoothstep(0.35, 0.65, bank) - 0.62) * 0.75 + (sheet - 0.5) * 0.55 * smoothstep(0.35, 0.9, y));
	c = floor(c * 26.0 + dots(p) * 0.96) / 26.0;
	// 별: 달밤에만
	vec2 cell = floor(p / 23.0), in_ = p - cell * 23.0;
	vec2 spot = floor(vec2(hash(cell + 3.0), hash(cell + 11.0)) * 19.0) + 2.0;
	float d = abs(in_.x - spot.x) + abs(in_.y - spot.y), big = step(0.86, hash(cell + 29.0));
	float on = step(d, 0.5) + step(d, 1.5) * big * 0.45;
	c += vec3(0.80, 0.90, 1.0) * on * step(0.42, hash(cell + 41.0)) * (0.55 + 0.45 * sin(time * 2.3 + hash(cell) * 40.0)) * calm * (1.0 - y * 0.8);
	COLOR = vec4(c, 1.0);
}
