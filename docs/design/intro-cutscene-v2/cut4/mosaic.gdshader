shader_type canvas_item;
// 초점이 안 맞은 눈: 화면을 큰 도트로 뭉갠다
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_nearest;
uniform float block = 1.;
void fragment(){ vec2 size = vec2(360., 640.); vec2 p = floor(SCREEN_UV * size); p = floor(p / block) * block + floor(block / 2.); COLOR = vec4(texture(scr, (min(p, size - 1.) + .5) / size).rgb, 1.); }
