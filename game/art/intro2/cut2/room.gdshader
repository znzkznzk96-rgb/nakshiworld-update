shader_type canvas_item;
// 타일 방: 등 세 줄이 저마다 비추는 몫(lit 빨강·초록·파랑)과 문으로 새어 드는 노란 빛(lit 투명도). 밝기는 계단으로 끊고 점으로 섞는다
uniform sampler2D lit : filter_nearest;
uniform float on[3];
uniform float glow = 0.0;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	vec4 l = texture(lit, UV);
	vec2 q = UV * vec2(textureSize(TEXTURE, 0)); float d = B[(int(q.y) & 3) * 4 + (int(q.x) & 3)] / 16. - .47;
	float a = clamp((l.r * on[0] + l.g * on[1] + l.b * on[2]) * 1.04, 0., 1.);
	float s = min(floor(pow(a, .8) * 11. + .5 + d * .9) / 11., 1.);
	float g = l.a * glow; float gs = clamp(floor(g * 10. + .5 + d * .9) / 10., 0., 1.);
	vec3 dark = c.rgb * c.rgb * vec3(.03, .05, .07);
	vec3 col = mix(dark, c.rgb, s);
	col = max(col, c.rgb * mix(vec3(1.04, .80, .40), vec3(1.), step(.985, l.a)) * gs * (1. - s));
	COLOR = vec4(col, 1.);
}
