shader_type canvas_item;
render_mode unshaded;
// 도트 구름: 그림의 밝기 단계에 시간대별 밝은 색과 그늘 색을 입힌다.
uniform vec4 lit : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.66, 0.83, 0.98, 1.0);
varying float fade;
void vertex() { fade = COLOR.a; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(shade.rgb, lit.rgb, c.r), c.a * fade);
}
