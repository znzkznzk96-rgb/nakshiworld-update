shader_type canvas_item;
// 빛이 닿지 않는 물속. 위쪽만 희미하게 푸르고 아래는 아무것도 보이지 않는다. 번개가 치면 빛줄기가 내리꽂힌다
uniform float span = 560.0;
uniform float time = 0.0;
uniform float flash = 0.0;
uniform float calm = 0.0;
uniform float bolt = 180.0;
uniform float lamp = 140.0;
uniform float glim = 1.0;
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
	vec2 p = floor(UV * vec2(360.0, span));
	float b = dots(p), y = p.y;
	// 어둠 속에서 무언가 지나가는 듯 천천히 일렁인다
	float murk = noise(p * vec2(0.010, 0.014) + vec2(time * 0.05, -time * 0.035)) * 0.65 + noise(p * vec2(0.024, 0.030) - vec2(time * 0.07, time * 0.02)) * 0.35;
	float near = exp(-y / 74.0), far = exp(-y / 215.0);
	vec3 c = vec3(0.004, 0.010, 0.017) + vec3(0.012, 0.085, 0.108) * near + vec3(0.003, 0.030, 0.043) * far * (0.35 + 1.1 * murk);
	c = mix(c, vec3(0.004, 0.014, 0.034) + vec3(0.03, 0.17, 0.33) * near + vec3(0.012, 0.075, 0.150) * far * (0.6 + 0.7 * murk), calm);
	// 빛줄기: 달밤에는 비스듬히 여러 갈래, 번개 때는 내리친 자리에서 부챗살로
	float u = p.x + y * 0.32;
	float shaft = pow(0.5 + 0.5 * sin(u * 0.055 + time * 0.13) * sin(u * 0.021 - time * 0.08 + 1.3), 3.0) + 0.4 * pow(0.5 + 0.5 * sin(u * 0.13 - time * 0.2), 6.0);
	c += vec3(0.05, 0.19, 0.27) * shaft * exp(-y / 190.0) * calm;
	float a = (p.x - bolt) / (y + 46.0);
	float fan = pow(noise(vec2(a * 9.0 + 4.0, time * 0.9)), 1.6) * 1.2 + 0.5 * pow(noise(vec2(a * 23.0, time * 1.7)), 2.0);
	float reach = exp(-y / 175.0) * (0.55 + 0.45 * exp(-a * a * 1.6));
	c += vec3(0.16, 0.56, 0.62) * flash * reach * (0.28 + 0.95 * fan);
	// 배의 등불이 물속으로 번진다
	float w = exp(-abs(p.x - lamp - y * 0.05) / (13.0 + y * 0.42)) * exp(-y / 46.0) * 0.45 * glim;
	c += vec3(0.55, 0.30, 0.10) * w;
	c = floor(c * 34.0 + b * 0.96) / 34.0;
	// 바다눈: 죽은 것들의 부스러기가 끝없이 가라앉는다
	for (int k = 0; k < 3; k++) {
		float f = float(k), g = 17.0 + f * 12.0;
		vec2 q = vec2(p.x + sin(time * 0.4 + f + y * 0.012) * 5.0 + time * (1.5 - f), y - time * (4.0 + f * 5.0));
		vec2 cell = floor(q / g), in_ = q - cell * g;
		vec2 spot = floor(vec2(hash(cell + f * 17.0), hash(cell + f * 31.0 + 5.0)) * (g - 1.0));
		float on = step(0.45, hash(cell + f * 47.0)) * step(abs(floor(in_.x) - spot.x) + abs(floor(in_.y) - spot.y), 0.5);
		float lit = (0.05 + 0.05 * f) * (0.6 + 0.4 * sin(time * 1.3 + hash(cell) * 40.0)) + flash * reach * 0.8 + w * 0.6 + calm * 0.10;
		c += vec3(0.62, 0.86, 0.88) * on * lit;
		c += vec3(0.20, 0.95, 0.85) * on * step(0.80, hash(cell + f * 61.0 + 9.0)) * pow(max(0.0, sin(time * 0.8 + hash(cell + 2.0) * 60.0)), 18.0) * 0.75 * (1.0 - calm);      // 이따금 스스로 빛나는 것
	}
	COLOR = vec4(c, 1.0);
}
