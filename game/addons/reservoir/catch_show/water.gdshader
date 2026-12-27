shader_type canvas_item;
// 물 그림은 번호(0 테두리 ~ 4 가장 밝은 곳)로 저장돼 있다. 칠할 색은 꼭짓점 색의 빨강 칸이 고른다(색 번호 / 8)
uniform vec4 ink[40] : source_color;
varying flat vec4 pick;
void vertex() { pick = COLOR; }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	int tone = clamp(int(t.r * 255.0 / 50.0), 0, 4);
	int row = clamp(int(pick.r * 8.0 + 0.5), 0, 7);
	COLOR = vec4(ink[row * 5 + tone].rgb, t.a * pick.a);
}
