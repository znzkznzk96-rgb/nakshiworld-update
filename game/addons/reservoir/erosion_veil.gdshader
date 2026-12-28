shader_type canvas_item;
// 백룸 그림을 네모 조각으로만 비춘다. 오른쪽과 아래로 갈수록 많고, 침식도가 오를수록 번진다. 몇 조각은 깜빡인다.
uniform vec4 spot = vec4(0.0, 0.0, 0.34, 270.0);   // 그림이 놓인 자리 x, y, 배율, 화면 너비
uniform float water = 298.0;
uniform float amount = 0.0;
uniform float clock = 0.0;
const float CELL = 32.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p);return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(px / CELL);
	vec2 at = spot.xy + (cell + 0.5) * CELL * spot.z;
	float n = soft(cell / 4.0 + 7.0) * 0.5 + rnd(cell) * 0.5;
	float edge = at.x / spot.w * 0.95 - 0.24 + amount * 0.16;
	float blink = rnd(cell + floor(clock * 1.6 + rnd(cell + 3.0) * 4.0));
	if (abs(n - edge) < 0.05) { n += blink > 0.5 ? 0.1 : -0.1; }
	bool safe = at.x < spot.w * 0.5 && at.y < water + 4.0;      // 낚시꾼 자리
	vec4 c = texture(TEXTURE, UV);
	c.a *= (n < edge && !safe) ? 1.0 : 0.0;
	COLOR = c;
}
