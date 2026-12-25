shader_type canvas_item;
// 한자리에 있는 거대한 물고기. 번개가 칠 때만 드러난다: 새까만 그림자 → 위에서부터 빛이 훑어 내려온 모습 → 도트로 흩어지며 어둠 속으로. 눈빛은 조금 더 남는다
uniform float flash = 0.0;
uniform float front = 0.0;
uniform float shade = 0.0;
uniform float eye = 0.0;
uniform float sink = 430.0;      // 이 줄부터 아래는 빛이 닿지 않는다(단추와 글자가 놓이는 곳)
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
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float bend = floor(sin(p.y * 0.055 + time * 2.6) * 1.1 + sin(p.y * 0.021 - time * 1.7) * 0.9 + 0.5);      // 물결에 굴절돼 도트 한 칸씩 일렁인다
	vec4 c = texture(TEXTURE, UV + vec2(bend, 0.0) * TEXTURE_PIXEL_SIZE);
	float b = dots(FRAGCOORD.xy), deep = p.y / 560.0;
	float lit = clamp(flash * 1.7 * (1.0 - smoothstep(front - 0.10, front + 0.14, deep)) * exp(-deep * 0.80) * (1.0 - 0.94 * smoothstep(sink - 150.0, sink + 10.0, p.y)), 0.0, 1.0);
	vec2 g = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p, h = mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * p;      // 물낯을 지난 빛의 그물무늬
	float net = 1.0 - smoothstep(0.02, 0.15, abs(noise(g * 0.060 + vec2(time * 0.7, -time * 0.4)) - noise(h * 0.052 + vec2(-time * 0.5, time * 0.6) + 7.0)));
	lit *= 0.90 + 0.34 * net * exp(-deep * 2.2);
	float lum = dot(c.rgb, vec3(0.32, 0.50, 0.18));
	vec3 cold = mix(vec3(lum) * vec3(0.55, 1.0, 1.10), c.rgb, 0.78);      // 번갯빛 아래의 차가운 색
	vec3 col = cold * (0.30 + 0.95 * lit) + vec3(0.20, 0.30, 0.30) * pow(lum, 2.0) * lit;
	float a = c.a * step(b * 0.92, lit * 1.5);
	col = mix(col, vec3(0.0, 0.012, 0.020), shade);
	a = max(a, c.a * step(0.5, shade) * step(b * 0.9, 1.5 - deep * 1.7));
	vec2 e = p - vec2(236.0, 109.0);
	float r = length(e * vec2(1.0, 1.2));
	float core = step(r, 6.5) * step(0.15, eye), halo = floor(exp(-r / 16.0) * eye * 6.0 + b) / 6.0 * 0.70;
	halo = max(halo, core);
	float all = halo + a * (1.0 - halo);
	COLOR = vec4(mix(col, mix(vec3(0.16, 0.88, 0.90), vec3(0.88, 1.0, 0.98), core), halo / max(all, 0.001)), all);
}
