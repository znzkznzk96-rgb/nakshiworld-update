shader_type canvas_item;
// 정전 구역: 랜턴 둘레에서만 불 켜진 사무실 그림이 드러난다. 해구는 그림 그대로다
uniform sampler2D lit : filter_nearest;
uniform bool lantern = false;
uniform vec2 lamp = vec2(62.0, 262.0);
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (lantern) {
		vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
		float grain = mod(cell.x + cell.y, 2.0) * 0.5;
		float d = length((at - lamp - vec2(14.0, 10.0)) * vec2(1.0, 1.15)) + sin(TIME * 7.0) * 0.8;
		float k = 1.0 - smoothstep(26.0, 112.0, d);
		k = floor(k * 7.0 + grain) / 7.0;
		c.rgb = mix(c.rgb, texture(lit, UV).rgb, clamp(k, 0.0, 1.0));
	}
	COLOR = c;
}
