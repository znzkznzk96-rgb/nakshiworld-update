shader_type canvas_item;
// 등 아홉 개가 저마다 비추는 몫(lit_a~c의 빨강·초록·파랑)을 켜진 만큼 더하고, 밝기를 계단으로 끊어 도트답게 어둠과 섞는다
uniform sampler2D lit_a : filter_nearest;
uniform sampler2D lit_b : filter_nearest;
uniform sampler2D lit_c : filter_nearest;
uniform float on[9];
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	vec3 a = texture(lit_a, UV).rgb, b = texture(lit_b, UV).rgb, d = texture(lit_c, UV).rgb;
	float l = a.r*on[0] + a.g*on[1] + a.b*on[2] + b.r*on[3] + b.g*on[4] + b.b*on[5] + d.r*on[6] + d.g*on[7] + d.b*on[8];
	vec2 q = UV * vec2(textureSize(TEXTURE, 0)); int i = (int(q.y) & 3) * 4 + (int(q.x) & 3);
	float s = min(floor(pow(clamp(l * 1.04, 0., 1.), .8) * 11. + .5 + (B[i] / 16. - .47) * .9) / 11., 1.);
	vec3 dark = c.rgb * c.rgb * vec3(.05, .06, .09);
	COLOR = vec4(mix(dark, c.rgb, s), c.a);
}
