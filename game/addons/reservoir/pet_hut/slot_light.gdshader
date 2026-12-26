shader_type canvas_item;
// 뽑기 무대 뒤의 바닷빛과 빛살. 폰 3픽셀짜리 도트로 끊어 그린다.
uniform vec2 area = vec2(270.0, 660.0);
uniform vec2 center = vec2(135.0, 330.0);
uniform vec3 high : source_color = vec3(0.16, 0.42, 0.66);
uniform vec3 low : source_color = vec3(0.05, 0.10, 0.32);
uniform vec4 ray : source_color = vec4(0.6, 0.85, 1.0, 0.3);
uniform float turn = 0.0;
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
void fragment() {
	vec2 dot_ = floor(UV * area / 0.75);
	vec2 p = (dot_ + 0.5) * 0.75;
	float b = bayer(dot_) + 0.03;
	vec3 c = mix(low, high, floor((1.0 - p.y / area.y) * 12.0 + b) / 12.0);
	vec2 q = p - center;
	float r = length(q);
	float beam = smoothstep(0.30, 0.75, 0.5 + 0.5 * sin(atan(q.y, q.x) * 16.0 + turn)) * clamp(1.25 - r / 360.0, 0.0, 1.0);
	float glow = clamp(1.0 - r / 210.0, 0.0, 1.0);
	float k = floor(clamp(max(beam * 0.75, glow) * ray.a, 0.0, 1.0) * 6.0 + b) / 6.0;
	COLOR = vec4(mix(c, ray.rgb, k * 0.8), 1.0);
}
