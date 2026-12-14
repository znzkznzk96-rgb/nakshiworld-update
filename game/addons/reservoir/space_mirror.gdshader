shader_type canvas_item;
// 6번 낚시터 발판이 물에 비친 모습: 위아래로 뒤집힌 그림을 가로로 흔들고 아래로 갈수록 옅게 한다.
uniform float cell = 0.02;
void fragment() {
	float t = TIME;
	float row = floor(UV.y / cell) * cell;
	float wob = (sin(row * 90.0 - t * 2.4) * 0.012 + sin(row * 37.0 + t * 1.3) * 0.008);
	vec4 c = texture(TEXTURE, vec2(UV.x + wob, UV.y));
	float fade = (1.0 - UV.y) * (1.0 - UV.y);
	c.rgb = mix(c.rgb, vec3(0.05, 0.25, 0.75), 0.45);
	c.a *= fade * 0.5;
	COLOR = c;
}
