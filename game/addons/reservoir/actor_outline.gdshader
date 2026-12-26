shader_type canvas_item;
render_mode unshaded;
// 낚시꾼·의자·고양이를 한 덩어리로 보고 바깥에 짙은 선 한 칸, 그 밖에 밝은 공기 한 칸을 두른다. 배경이 복잡해도 윤곽이 산다
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 ink : source_color = vec4(0.075, 0.050, 0.085, 1.0);
uniform vec4 air : source_color = vec4(0.86, 0.95, 1.0, 0.45);
float body(vec2 uv) { return step(0.72, textureLod(screen_texture, uv, 0.0).a); }
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) { c.rgb /= c.a; }
	if (c.a < 0.72) {
		float near = max(max(body(SCREEN_UV + vec2(px.x, 0.0)), body(SCREEN_UV - vec2(px.x, 0.0))), max(body(SCREEN_UV + vec2(0.0, px.y)), body(SCREEN_UV - vec2(0.0, px.y))));
		if (near > 0.5) { c = vec4(mix(ink.rgb, c.rgb, c.a * 0.3), ink.a); }
		else {
			float far = 0.0;
			for (int i = 0; i < 8; i++) {
				vec2 o = vec2(ivec2[8](ivec2(2, 0), ivec2(-2, 0), ivec2(0, 2), ivec2(0, -2), ivec2(1, 1), ivec2(-1, 1), ivec2(1, -1), ivec2(-1, -1))[i]);
				far = max(far, body(SCREEN_UV + o * px));
			}
			if (far > 0.5) { c = vec4(mix(air.rgb, c.rgb, c.a), max(c.a, air.a)); }
		}
	}
	COLOR = c;
}
