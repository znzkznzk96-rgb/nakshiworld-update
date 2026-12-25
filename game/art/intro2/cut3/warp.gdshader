shader_type canvas_item;
// 화면 전체를 줄마다 정수 도트로 밀어 일렁임과 뒤틀림을 만든다
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_nearest;
uniform float amp = 0.;
uniform float glitch = 0.;
uniform float seed = 0.;
uniform float tm = 0.;
float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){
	vec2 size = vec2(360., 640.); vec2 px = floor(SCREEN_UV * size);
	float off = floor(sin(px.y * .13 + tm * 5.) * amp + .5), band = floor(px.y / 10.);
	if (hash(vec2(band, seed)) < glitch) off += floor((hash(vec2(band, seed + 7.)) - .5) * 30.);
	COLOR = vec4(texture(scr, vec2(clamp(px.x + off, 0., 359.) + .5, px.y + .5) / size).rgb, 1.);
}
