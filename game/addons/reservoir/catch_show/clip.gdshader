shader_type canvas_item;
// 네모 창(box) 또는 둥근 유리(hole: 가운데와 반지름) 밖을 자른다. 자리는 그리는 쪽의 칸 좌표
uniform vec4 box = vec4(-9999.0, -9999.0, 9999.0, 9999.0);
uniform vec3 hole = vec3(0.0);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	if (at.x < box.x || at.y < box.y || at.x > box.z || at.y > box.w) discard;
	if (hole.z > 0.0 && distance(at, hole.xy) > hole.z) discard;
}
