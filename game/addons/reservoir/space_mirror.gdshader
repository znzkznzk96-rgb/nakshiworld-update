shader_type canvas_item;
// 6번 낚시터 발판·바위가 물에 비친 모습: 뒤집힌 그림을 가로 줄 단위로 일렁이고, 아래로 갈수록 옅게 한다. 줄마다 끊겨 보이는 물결 느낌.
uniform float cell = 0.03;
void fragment() {
	float t = TIME;
	float row = floor(UV.y / cell) * cell;
	float amp = 0.006 + UV.y * 0.03;
	float wob = sin(row * 70.0 - t * 1.8) * amp + sin(row * 29.0 + t * 1.1) * amp * 0.6;
	vec4 c = texture(TEXTURE, vec2(UV.x + wob, UV.y));
	float stripe = 0.78 + 0.22 * sin(row * 140.0 - t * 2.2); // 물결 줄무늬
	float fade = pow(1.0 - UV.y, 1.3);
	c.rgb = mix(c.rgb, vec3(0.04, 0.22, 0.72), 0.4) * stripe;
	c.a *= fade * 0.8;
	COLOR = c;
}
