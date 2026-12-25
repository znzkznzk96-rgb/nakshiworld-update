shader_type canvas_item;
// 같은 그림 두 벌(밤, 번개가 비친 순간)을 번쩍임에 맞춰 섞는다. 번개에서 먼 곳은 덜 밝아지고, 섞이는 자리는 도트 무늬로 끊는다
uniform sampler2D lit : filter_nearest, repeat_enable;
uniform float flash = 0.0;
uniform vec2 bolt = vec2(180.0, 0.0);
uniform vec2 origin = vec2(0.0);
uniform float reach = 170.0;
uniform float base = 0.35;
uniform float shift = 0.0;
uniform float calm = 0.0;
uniform float fade = 1.0;
varying vec2 at;
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void vertex() { at = VERTEX + origin; }
void fragment() {
	vec2 uv = vec2(UV.x + floor(shift) * TEXTURE_PIXEL_SIZE.x, UV.y);
	vec4 d = texture(TEXTURE, uv);
	vec3 l = texture(lit, uv).rgb;
	float near = exp(-length((at - bolt) * vec2(1.0, 0.3)) / reach);
	float k = clamp(flash * (base + near * 1.5), 0.0, 1.0);
	k = floor(k * 6.0 + dots(FRAGCOORD.xy)) / 6.0;
	vec3 moon = mix(d.rgb, l, 0.36) * vec3(0.62, 0.84, 1.30);      // 이음 장면의 달밤
	moon = mix(moon, d.rgb, smoothstep(0.10, 0.34, d.r - d.b));      // 창문 불빛은 달밤에도 따뜻하게
	COLOR = vec4(mix(mix(d.rgb, moon, calm), l, k), d.a * fade);
}
