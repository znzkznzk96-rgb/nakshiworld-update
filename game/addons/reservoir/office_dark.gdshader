shader_type canvas_item;
// 5번 낚시터 물속 어둠: 수면 아래는 깊어질수록 검고, 캐릭터 머리 랜턴 빛줄기 안에서만 보인다. 좌표는 게임 논리 px.
uniform float water_y = 250.0;
uniform vec2 lamp = vec2(40.0, 190.0);
uniform vec2 aim = vec2(176.0, 330.0);
uniform vec2 view_size = vec2(270.0, 660.0);
uniform float flicker = 1.0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp;
	float depth = p.y - water_y;
	float base = smoothstep(0.0, 38.0, depth) * 0.9;
	vec2 d = normalize(aim - lamp);
	vec2 v = p - lamp;
	float along = max(dot(v, d), 0.0);
	float across = length(v - d * dot(v, d));
	float w = 8.0 + along * 0.36;
	float cone = (1.0 - smoothstep(w * 0.35, w, across)) * smoothstep(0.0, 14.0, along) * exp(-along / 280.0);
	float lit = clamp(cone, 0.0, 1.0) * flicker;
	float dark_a = base * (1.0 - lit * 0.96);
	float haze = lit * 0.18 * step(0.0, depth);
	vec3 dark = vec3(0.0, 0.02, 0.045);
	vec3 light = vec3(0.70, 1.0, 0.91);
	float a = dark_a + haze;
	COLOR = vec4((dark * dark_a + light * haze) / max(a, 0.0001), clamp(a, 0.0, 1.0));
}
