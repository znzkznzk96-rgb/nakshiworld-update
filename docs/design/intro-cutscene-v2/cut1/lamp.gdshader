shader_type canvas_item;
// 헤드램프: 화면 한가운데 민트빛 둥근 빛. 수첩과 움직이는 손이 같은 빛을 받도록 화면 좌표로 계산하고, 빛 둘레는 계단으로 끊어 점으로 섞는다
uniform float gain = 1.;
uniform vec2 at = vec2(182., 306.);
uniform vec2 size = vec2(150., 158.);
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	ivec2 p = ivec2(FRAGCOORD.xy); vec2 q = (vec2(p) + .5 - at) / size;
	float d = (B[(p.y & 3) * 4 + (p.x & 3)] + .5) / 16.;
	float r = length(q);
	float k = 1. - smoothstep(.60, 1.14, r);
	k = floor(k * 6. + d * .98) / 6.;
	float v = 1. - smoothstep(.7, 2.3, r); v = floor(v * 5. + d * .98) / 5.;   // 복도 등에서 오는 약한 빛
	vec3 amb = mix(vec3(.24, .205, .18), vec3(.50, .435, .34), v);
	vec3 lamp = vec3(.62, 1.06, .93);
	COLOR = vec4(c.rgb * mix(amb, lamp, k) * gain, c.a);
}
