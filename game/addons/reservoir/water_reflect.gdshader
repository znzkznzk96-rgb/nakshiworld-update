shader_type canvas_item;
render_mode blend_add;
// 마을 물 위에 얹는 완만한 물결 띠(점·격자 없음). 원본 물 그림 위에 더해진다.

uniform float speed : hint_range(0.1, 3.0) = 0.55;
uniform float alpha_strength : hint_range(0.0, 1.0) = 0.3;
uniform float wave_count : hint_range(3.0, 20.0) = 9.0;
uniform float sway_x : hint_range(0.0, 0.06) = 0.015;
uniform float left_fade : hint_range(0.0, 1.0) = 0.0;   // 왼쪽 가장자리를 부드럽게(0이면 사용 안 함)
uniform vec4 wave_color : source_color = vec4(0.65, 0.92, 1.0, 1.0);

void fragment() {
	float t = TIME * speed;

	float bend = sin(UV.x * 6.2831 * 1.5 + t * 1.1) * sway_x
	           + cos(UV.x * 6.2831 * 3.0 - t * 0.75) * (sway_x * 0.45);

	float coord = (UV.y + bend) * wave_count * 6.2831;

	float layer1 = smoothstep(0.35, 0.92, 0.5 + 0.5 * sin(coord - t * 1.4));
	float layer2 = smoothstep(0.45, 0.95, 0.5 + 0.5 * cos(coord * 1.45 + t * 0.9)) * 0.55;

	// 하단 버튼 영역에서 너무 밝아지지 않도록 위쪽 중심 페이드
	float y_fade = smoothstep(0.0, 0.12, UV.y) * mix(1.0, 0.45, UV.y);

	float x_fade = left_fade > 0.0 ? smoothstep(0.0, left_fade, UV.x) : 1.0;
	float m = clamp((layer1 + layer2) * y_fade * x_fade * alpha_strength, 0.0, 0.65);
	COLOR = vec4(wave_color.rgb * m, m);
}
