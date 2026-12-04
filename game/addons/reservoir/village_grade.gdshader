shader_type canvas_item;
render_mode unshaded;
// 마을 후처리: 위·아래·좌우 가장자리만 흐리게(틸트시프트), 밝은 곳 번짐(블룸), 비네트와 따뜻한 색보정.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 v_per_px = vec2(0.0037, 0.0015);
uniform float blur_px = 1.7;
uniform float bloom = 0.32;
uniform float vignette = 0.26;
uniform vec3 tint = vec3(1.0);   // 시간대 색(곱하기)
uniform float warm = 1.0;        // 따뜻한 색보정 세기(노을 1, 낮·밤 0)
vec3 disk(vec2 uv, float r, int n){
	vec3 sum = vec3(0.0);
	for (int i = 0; i < n; i++){
		float a = float(i) * 2.39996;
		float d = sqrt((float(i) + 0.5) / float(n));
		sum += texture(screen_tex, uv + vec2(cos(a), sin(a)) * d * r * v_per_px).rgb;
	}
	return sum / float(n);
}
void fragment(){
	float ey = abs(UV.y * 2.0 - 1.0);
	float ex = abs(UV.x * 2.0 - 1.0);
	// 맨 가장자리는 효과를 0으로 되돌려 위·아래 UI와 이음새가 보이지 않게 한다.
	float fade = smoothstep(0.0, 0.07, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float amt = max(smoothstep(0.5, 0.88, ey) * (1.0 - smoothstep(0.88, 1.0, ey)), smoothstep(0.85, 1.0, ex) * 0.5);
	if (UV.y > 0.5) amt *= 0.4;  // 아래쪽 물 반사는 살린다
	vec3 col = amt > 0.02 ? disk(SCREEN_UV, blur_px * amt, 12) : texture(screen_tex, SCREEN_UV).rgb;
	vec3 wide = disk(SCREEN_UV, 3.2, 10);
	float lum = dot(wide, vec3(0.3, 0.59, 0.11));
	col += wide * smoothstep(0.6, 1.0, lum) * bloom;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, 1.10);
	col *= mix(vec3(1.0), vec3(1.12, 0.98, 0.84), warm);
	col += vec3(0.07, 0.03, -0.02) * l * warm;
	col = (col - 0.5) * 1.07 + 0.5;
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	col *= 1.0 - vignette * smoothstep(0.35, 0.8, d);
	vec3 orig = texture(screen_tex, SCREEN_UV).rgb;
	COLOR = vec4(mix(orig, clamp(col, 0.0, 1.0), fade) * tint, 1.0);
}
