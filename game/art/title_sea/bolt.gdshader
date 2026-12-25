shader_type canvas_item;
render_mode blend_add;
// 번개 한 줄기(bolt.png의 한 칸). 위에서부터 뻗어 내려와, 번쩍이고, 끊어졌다 다시 이어지고, 도트로 부서지며 사라진다
uniform float cell = 0.0;
uniform float age = 9.0;
uniform float power = 1.0;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void fragment() {
	vec3 t = texture(TEXTURE, vec2(UV.x + cell / 6.0, UV.y)).rgb;
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float grown = step(t.g, age / 0.055);
	float glow = age < 0.055 ? 0.45 : age < 0.12 ? 1.0 : age < 0.155 ? 0.22 : age < 0.225 ? 0.88 : age < 0.26 ? 0.40 : age < 0.31 ? 0.72 : 0.60 * exp(-(age - 0.31) / 0.16);
	glow *= power;
	float left = age < 0.31 ? 1.0 : clamp(1.0 - (age - 0.31) / 0.62, 0.0, 1.0);      // 줄기는 도트가 듬성듬성 빠지며 남는다
	float i = t.r * grown * step(hash(p + 3.0), left * 1.25) * (0.35 + 0.65 * glow) * power;
	vec3 c = vec3(0.0);
	c = mix(c, vec3(0.16, 0.26, 0.62), step(0.10, i));
	c = mix(c, vec3(0.30, 0.55, 0.95), step(0.22, i));
	c = mix(c, vec3(0.62, 0.88, 1.0), step(0.40, i));
	c = mix(c, vec3(1.0), step(0.66, i));
	float h = floor(t.b * grown * glow * 7.0 + dots(FRAGCOORD.xy)) / 7.0;
	COLOR = vec4(c + vec3(0.16, 0.34, 0.80) * h, 1.0);
}
