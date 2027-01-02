shader_type canvas_item;
// 태고의 바다는 용암과 호박이 숨 쉬듯 밝아지고 먼 공기가 어른거린다. 멈춘 미래는 창과 간판이 이따금 깜박이고, 시간이 튀면 색이 빠진다
uniform int era = 1;
uniform float still = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE, cell = floor(UV * size);vec2 at = cell;
	if (era == 1 && cell.y > 236.0 && cell.y < 364.0) { at.x += floor(sin(cell.y * 0.35 + TIME * 3.0) * 0.5 + 0.5) * step(0.55, rnd(vec2(floor(cell.y / 5.0), floor(TIME * 2.0)))); }
	vec3 c = texture(TEXTURE, (at + 0.5) / size).rgb;
	float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b));
	if (era == 1) { float hot = smoothstep(0.62, 0.95, c.r) * smoothstep(0.35, 0.70, hi - lo);c *= 1.0 + hot * (0.20 * sin(TIME * 1.7 + cell.y * 0.05 + cell.x * 0.03) - 0.06); }
	else {
		vec3 l2 = texture(TEXTURE, (at + vec2(-2.5, 0.5)) / size).rgb, r2 = texture(TEXTURE, (at + vec2(3.5, 0.5)) / size).rgb;float around = max(max(l2.r, max(l2.g, l2.b)), max(r2.r, max(r2.g, r2.b)));
		float lit = smoothstep(0.50, 0.75, hi) * smoothstep(0.10, 0.30, hi - lo) * smoothstep(0.18, 0.30, hi - around);vec2 room = floor(cell / vec2(3.5, 4.3));
		float beat = floor(TIME * 0.35 + rnd(room) * 9.0);if (rnd(room + beat) < 0.07) { c = mix(c, c * 0.35, lit); }
		vec2 board = floor(cell / vec2(24.0, 40.0));if (rnd(board + floor(TIME * 11.0)) < 0.012) { c = mix(c, c * 0.45, lit); }
		float gray = dot(c, vec3(0.30, 0.55, 0.15));c = mix(c, vec3(gray) * vec3(0.92, 1.0, 1.12), still);
	}
	COLOR = vec4(c, 1.0);
}
