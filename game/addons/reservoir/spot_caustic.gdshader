shader_type canvas_item;
render_mode blend_add, unshaded;
// 물결을 지나온 빛 그물을 물에 닿은 벽과 기둥에 일렁이게 한다. 그림(TEXTURE)은 빛이 닿는 자리와 세기, sheet는 8장면 가로 띠(한 장면 64x64 도트).
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform float clock = 0.0;
uniform vec4 glow : source_color = vec4(1.0);
float net(ivec2 cell, int scene) { return texelFetch(sheet, ivec2(cell.x + scene * 64, cell.y), 0).a; }
void fragment() {
	ivec2 cell = ivec2(mod(floor(UV / TEXTURE_PIXEL_SIZE) + vec2(floor(clock * 2.5), 0.0), 64.0));
	int scene = int(mod(floor(clock * 6.0), 8.0));
	COLOR = vec4(glow.rgb, texture(TEXTURE, UV).r * mix(net(cell, scene), net(cell, (scene + 1) % 8), fract(clock * 6.0)) * glow.a);
}
