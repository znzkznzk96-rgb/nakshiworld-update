shader_type canvas_item;
// 기계 위에 덮는 어둠과 퍼지는 고리. hole 안쪽은 밝게 남긴다.
uniform vec2 area = vec2(270.0, 660.0);
uniform vec4 hole = vec4(0.0);          // 왼쪽, 위, 오른쪽, 아래
uniform float dark = 0.0;
uniform vec3 ring_at = vec3(0.0, 0.0, -1.0);   // 가운데와 반지름
uniform vec4 ring_ink : source_color = vec4(1.0, 0.95, 0.7, 1.0);
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
void fragment() {
	vec2 dot_ = floor(UV * area / 0.75);
	vec2 p = (dot_ + 0.5) * 0.75;
	float b = bayer(dot_) + 0.03;
	vec2 out_ = max(max(hole.xy - p, p - hole.zw), vec2(0.0));
	float d = clamp(length(out_) / 46.0, 0.0, 1.0);
	float a = floor(d * 4.0 + b) / 4.0 * dark;
	vec4 c = vec4(0.02, 0.01, 0.08, a);
	if (ring_at.z > 0.0) {
		float r = length(p - ring_at.xy) - ring_at.z;
		float w = 5.0 + ring_at.z * 0.10;
		float k = clamp(1.0 - abs(r) / w, 0.0, 1.0) * clamp(1.0 - ring_at.z / 260.0, 0.0, 1.0);
		float v = floor(k * 4.0 + b) / 4.0;
		c = mix(c, vec4(ring_ink.rgb, 1.0), v * ring_ink.a);
	}
	COLOR = c;
}
