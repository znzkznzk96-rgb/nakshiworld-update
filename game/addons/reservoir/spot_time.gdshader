shader_type canvas_item;
render_mode unshaded;
// 새벽·낮·저녁·밤 그림을 도트 한 칸씩 흩뜨려 다음 시간대로 바꾼다.
uniform sampler2D dawn : filter_nearest, repeat_disable;
uniform sampler2D day : filter_nearest, repeat_disable;
uniform sampler2D dusk : filter_nearest, repeat_disable;
uniform sampler2D night : filter_nearest, repeat_disable;
uniform int from_phase = 1;
uniform int to_phase = 1;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
float bayer2(vec2 p) { p = floor(mod(p, 2.0)); return mod(3.0 * p.x + 2.0 * p.y - 4.0 * p.x * p.y, 4.0); }
float bayer8(vec2 p) { return (16.0 * bayer2(p) + 4.0 * bayer2(floor(p / 2.0)) + bayer2(floor(p / 4.0)) + 0.5) / 64.0; }
void fragment() {
	int phase = bayer8(floor(UV / TEXTURE_PIXEL_SIZE)) < amount ? to_phase : from_phase;
	vec4 c = phase == 0 ? texture(dawn, UV) : phase == 1 ? texture(day, UV) : phase == 2 ? texture(dusk, UV) : texture(night, UV);
	COLOR = c * tint;
}
