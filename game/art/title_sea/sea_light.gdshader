shader_type canvas_item;
render_mode blend_add;
// 물속으로 내려오는 빛줄기와 배의 등불 빛. 도트 칸마다 세기를 몇 단계로 끊는다
uniform float span = 420.0;
uniform float time = 0.0;
uniform float calm = 0.0;
uniform float flash = 0.0;
uniform float lamp = 108.0;
float dots(vec2 p) {
	ivec2 q = ivec2(int(p.x) & 3, int(p.y) & 3);
	return (float((((q.x ^ q.y) & 1) << 3) | ((q.y & 1) << 2) | ((((q.x >> 1) ^ (q.y >> 1)) & 1) << 1) | (q.y >> 1)) + 0.5) / 16.0;
}
void fragment() {
	vec2 p = floor(UV * vec2(270.0, span));
	float u = p.x + p.y * 0.30;
	float beam = 0.5 + 0.5 * sin(u * 0.071 + time * 0.13) * sin(u * 0.029 - time * 0.09 + 1.3);
	beam = pow(beam, 3.0) + 0.45 * pow(0.5 + 0.5 * sin(u * 0.17 - time * 0.21), 6.0);
	float v = beam * exp(-p.y / 150.0) * (0.20 + 0.52 * calm + flash * 0.75);
	float w = exp(-abs(p.x - lamp - p.y * 0.05) / (9.0 + p.y * 0.38)) * exp(-p.y / 40.0) * (0.55 + 0.06 * sin(time * 5.3) + 0.04 * sin(time * 8.9));
	float b = dots(p);
	v = floor(v * 7.0 + b) / 7.0;
	w = floor(w * 6.0 + b) / 6.0;
	COLOR = vec4(vec3(0.17, 0.42, 0.50) * v + vec3(0.62, 0.34, 0.11) * w, 1.0);
}
