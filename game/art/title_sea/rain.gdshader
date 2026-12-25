shader_type canvas_item;
// 비 네 겹. 한 줄 한 줄이 도트 한 칸 굵기로 비스듬히 떨어지고, 바람이 몰아칠 때마다 짙어졌다 옅어진다
uniform vec2 size = vec2(360.0, 340.0);
uniform float time = 0.0;
uniform float amount = 1.0;
uniform float flash = 0.0;
uniform float lamp = 140.0;
uniform float lamp_y = 290.0;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(UV * size);
	vec3 c = vec3(0.0);
	float a = 0.0;
	float gust = 0.52 + 0.80 * noise(vec2(p.x * 0.007 + p.y * 0.004 + time * 0.42, time * 0.23));
	for (int k = 0; k < 4; k++) {      // 마지막 겹은 눈앞을 스치는 굵은 빗줄기
		float f = float(k);
		float x = p.x + floor(p.y * (0.27 + f * 0.05));      // 왼쪽 아래로 들이친다
		float gap = k == 3 ? 46.0 : 6.0 + f * 5.0, cell = floor(x / gap);
		float r = hash(vec2(cell, f * 13.0 + 3.0)), r2 = hash(vec2(cell, f * 29.0 + 7.0));
		if (abs(floor(x - cell * gap) - floor(r * (gap - 1.0)) - (k == 3 ? 0.5 : 0.0)) > 0.5 || r2 > gust * amount) { continue; }
		float period = 58.0 + 74.0 * r2 + f * 34.0;
		float y = mod(p.y - time * (300.0 + f * 165.0) * (0.88 + 0.24 * r) + r * 977.0, period);
		float len = 4.0 + f * 5.0 + r2 * 5.0;
		if (y < len) {
			float s = (k == 3 ? 0.17 : 0.15 + 0.13 * f) * (0.45 + 0.55 * y / len);      // 끝이 가장 밝다
			float warm = exp(-length(vec2(p.x - lamp, p.y - lamp_y)) / 30.0);
			a = max(a, min(1.0, s + flash * 0.55 + warm * 0.4));
			c = mix(mix(vec3(0.42, 0.60, 0.70), vec3(0.86, 0.97, 1.0), clamp(flash * 1.6, 0.0, 1.0)), vec3(1.0, 0.74, 0.40), clamp(warm * 1.3, 0.0, 1.0));
		}
	}
	COLOR = vec4(c, a);
}
