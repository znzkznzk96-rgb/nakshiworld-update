shader_type canvas_item;
// 거대한 물고기: 점마다 가까운 뼈 넷을 따라가고, 수염과 지느러미 끝은 물결에 나부낀다. 번개 빛은 위에서 아래로 번진다
uniform vec2 rest[17];
uniform vec4 pose[17];
uniform float time = 0.0;
uniform float flash = 0.0;
uniform float front = 0.0;
uniform float see = 0.0;
uniform float eye = 0.0;
uniform float water = 238.0;
uniform float rough = 1.0;
uniform float left = 0.0;
varying vec2 at;
void vertex() {
	vec2 q = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		int b = int(CUSTOM0[i] + 0.5);
		vec2 d = VERTEX - rest[b];
		vec4 o = pose[b];
		q += CUSTOM1[i] * (o.xy + vec2(d.x * o.z - d.y * o.w, d.x * o.w + d.y * o.z));
	}
	float ph = COLOR.g * 13.8;      // 등뼈에서 300쯤 떨어지면 한 물결
	q += COLOR.r * vec2(sin(time * 1.7 - ph) * 12.0, cos(time * 1.4 - ph * 1.1 + 1.0) * 20.0);
	VERTEX = q;
	at = (MODEL_MATRIX * vec4(q, 0.0, 1.0)).xy;
	COLOR = vec4(1.0);
}
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void fragment() {
	// 물 밖으로는 나오지 않는다(title_storm.gd wave_y와 같은 식)
	float x = at.x - left;
	if (at.y < water + 12.0 + (sin(x * 0.043 + time * 2.55) * 11.5 + sin(x * 0.091 - time * 3.35) * 3.6) * rough) discard;
	vec4 c = texture(TEXTURE, UV);
	float deep = clamp((at.y - water) / 420.0, 0.0, 1.0);
	float lit = flash * (1.0 - smoothstep(front - 0.10, front + 0.12, deep)) * exp(-deep * 1.25);
	float on = clamp(lit * 1.75, 0.0, 1.0);
	float lum = dot(c.rgb, vec3(0.35, 0.45, 0.20));
	vec3 dark = mix(vec3(0.015, 0.10, 0.17), vec3(0.16, 0.55, 0.68), lum * 1.25);
	vec3 col = mix(dark, c.rgb * vec3(1.05, 1.15, 1.20), on);
	float a = c.a * clamp(see * (1.0 - deep * 0.55) * (0.55 + lum * 1.6) * 2.0 + on * 1.1, 0.0, 1.0);
	// 어둠 속에서도 빛나는 눈
	vec2 e = UV * vec2(941.0, 1672.0) - vec2(595.0, 238.0);
	float r = length(e * vec2(1.0, 1.25));
	float core = (1.0 - smoothstep(8.0, 17.0, r)) * eye;
	float halo = floor(exp(-r / 36.0) * eye * 6.0 + dots(FRAGCOORD.xy)) / 6.0 * 0.62;
	halo = halo + core * (1.0 - halo);
	float all = halo + a * (1.0 - halo);
	COLOR = vec4(mix(col, mix(vec3(0.16, 0.88, 0.90), vec3(0.88, 1.0, 0.98), core), halo / max(all, 0.001)), all);
}
