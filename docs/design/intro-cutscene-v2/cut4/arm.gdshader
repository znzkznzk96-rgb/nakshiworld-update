shader_type canvas_item;
// 시계 찬 팔: 달빛(tint)을 받고, 경고 화면이 켜지면 시계 둘레 살갗과 소매에 주황빛(glow)이 번진다
uniform vec3 tint = vec3(1.);
uniform float glow = 0.;
uniform vec2 at = vec2(192., 161.);
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment(){
	vec4 c = texture(TEXTURE, UV); vec2 px = floor(UV * vec2(360., 320.)); ivec2 p = ivec2(px);
	float d = (B[(p.y % 4) * 4 + (p.x % 4)] + .5) / 16., k = clamp(1. - (length(px + .5 - at) - 31.) / 40., 0., 1.);
	k = floor(k * k * 4. + d) / 4.;
	COLOR = vec4(c.rgb * (tint + vec3(.85, .30, -.05) * k * glow), c.a);
}
