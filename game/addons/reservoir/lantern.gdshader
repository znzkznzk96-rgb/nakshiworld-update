shader_type canvas_item;
render_mode unshaded;
// 안전모 랜턴 빛. 뒤에 그려진 배경을 읽어 그대로 밝히므로 어두운 나무와 물이 제 색을 되찾는다. 도트 칸마다 아홉 단계로 끊는다
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 lamp;      // 랜턴 자리(이 판의 왼쪽 위에서 잰 칸)
uniform vec2 aim = vec2(1.0, 0.1);
uniform float strength = 0.0;
uniform float time = 0.0;
uniform float shore = 60.0;      // 수면 단면이 시작되는 높이
uniform float reach = 175.0;
varying vec2 place;
void vertex() { place = VERTEX; }
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void fragment() {
	vec2 cell = floor(place / 0.75), p = (cell + 0.5) * 0.75, d = p - lamp;
	float far = length(d), side = abs(atan(d.x * aim.y - d.y * aim.x, dot(d, aim)));
	float cone = smoothstep(0.62, 0.16, side) * pow(max(0.0, 1.0 - far / reach), 1.15) * smoothstep(2.0, 16.0, far);
	float halo = pow(max(0.0, 1.0 - far / 78.0), 1.5) * 1.0;
	float light = max(cone, halo) * (0.965 + 0.035 * sin(time * 7.0) * sin(time * 4.3));
	if (p.y > shore) { light *= 0.62 * max(0.0, 1.0 - (p.y - shore) / 70.0); }      // 물속으로는 짧게 스민다
	else if (p.y > shore - 52.0 && d.x > 34.0) { light *= 0.80 + 0.34 * sin(p.y * 1.15 + time * 2.2 + sin(p.x * 0.13) * 1.6); }      // 물 위의 일렁임
	light = floor(clamp(light, 0.0, 1.0) * 9.0 + dots(cell)) / 9.0 * strength;
	vec3 base = texture(scene, SCREEN_UV).rgb;
	light *= 1.0 - 0.72 * dot(base, vec3(0.30, 0.55, 0.15));      // 이미 밝은 곳은 더 태우지 않는다
	COLOR = vec4(base * (1.0 + light * vec3(3.6, 2.35, 0.75)) + vec3(0.150, 0.098, 0.020) * light, 1.0);
}
