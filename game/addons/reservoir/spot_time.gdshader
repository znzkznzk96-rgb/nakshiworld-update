shader_type canvas_item;
render_mode unshaded;
// 새벽·낮·저녁·밤 그림을 다음 시간대로 서서히 바꾼다. 네 장은 빛만 다르고 자리가 똑같아서 섞어도 번지지 않는다.
uniform sampler2D dawn : filter_nearest, repeat_disable;
uniform sampler2D day : filter_nearest, repeat_disable;
uniform sampler2D dusk : filter_nearest, repeat_disable;
uniform sampler2D night : filter_nearest, repeat_disable;
uniform int from_phase = 1;
uniform int to_phase = 1;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float sway = 0.0;   // 흔들리는 풀·덩굴의 끝이 움직이는 폭(도트). 음수면 아래가 뿌리, 0이면 가만히 있는 그림
varying vec4 tint;
void vertex() { tint = COLOR; }
vec4 pick(int phase, vec2 uv) { return phase == 0 ? texture(dawn, uv) : phase == 1 ? texture(day, uv) : phase == 2 ? texture(dusk, uv) : texture(night, uv); }
void fragment() {
	vec2 at = UV;
	if (sway != 0.0) { float loose = sway > 0.0 ? UV.y : 1.0 - UV.y;at.x += floor(sin(TIME * 1.1 + UV.x * 9.0 + loose * 2.2) * abs(sway) * loose * loose + 0.5) * TEXTURE_PIXEL_SIZE.x; }
	vec4 a = pick(from_phase, at);vec4 b = pick(to_phase, at);float alpha = mix(a.a, b.a, amount);
	COLOR = vec4(mix(a.rgb * a.a, b.rgb * b.a, amount) / max(alpha, 0.001), alpha) * tint;
}
