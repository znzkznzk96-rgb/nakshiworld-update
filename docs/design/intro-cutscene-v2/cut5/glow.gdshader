shader_type canvas_item;
// 달만 밝히기: 로고가 뜰 때 달 안쪽이 계단식으로 환해진다
uniform vec3 moon = vec3(180., 288., 168.);   // 그림 좌표(위로 30줄 더 있음)
uniform float boost = 0.;
uniform float tm = 0.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
void fragment(){
	vec2 size = vec2(textureSize(TEXTURE, 0)); vec2 p = floor(UV * size); vec3 c = texture(TEXTURE, UV).rgb; float dz = B[(int(p.y) & 3) * 4 + (int(p.x) & 3)] / 16.;
	float d = distance(p + .5, moon.xy);
	if (d < moon.z) c = min(c * (1. + .20 * boost) + .04 * boost, vec3(1.));
	float g = exp(-max(d - moon.z, 0.) / 46.) * step(moon.z, d); g = floor(g * 7. + dz) / 7.; c += vec3(.42, .60, 1.) * g * (.05 + .20 * boost + .02 * sin(tm * 1.4));
	COLOR = vec4(c, 1.);
}
