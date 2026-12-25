shader_type canvas_item;
// 바닥이 깨지기 전까지 남아 있는 얕은 물의 일렁임(2컷 끝에서 이어진다)
uniform float tm = 0.;
uniform float fade = 1.;
const float B[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float net(vec2 p, float t){
	vec2 i = floor(p), f = fract(p); float a = 9., b = 9.;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float d = length(g + .5 + .4 * sin(t + 6.2831 * h2(i + g)) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
	return b - a;
}
void fragment(){
	vec2 px = floor(FRAGCOORD.xy); float q = floor(tm * 12.) / 12., dz = B[(int(px.y) & 3) * 4 + (int(px.x) & 3)] / 16.;
	vec2 w = (px - vec2(180., 320.)) * (1500. / (px.y + 1100.)) / 50.; w += .20 * sin(w.yx * 2.7 + vec2(q * .8, -q * .7)) + .10 * sin(w.yx * 5.9 + vec2(-q * 1.3, q * 1.1));
	float c = max(1. - smoothstep(0., .20, net(w, q)), .5 * (1. - smoothstep(0., .13, net(w * 1.6 + 7.3, -q * .85 + 2.)))); c = floor(c * 3. + dz * .95) / 3.;
	COLOR = vec4(.62, .97, .96, c * .80 * fade);
}
