shader_type canvas_item;
// 하늘에서 본 저수지: 물 위의 달과 물결만 줄마다 일렁이고, 불빛은 아주 조금 흔들린다
uniform float tm = 0.;
uniform float hit = -1.;   // 첨벙 뒤 지난 시간
uniform vec3 area = vec3(184., 322., 133.);
float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){
	vec2 size = vec2(360., 640.); vec2 px = floor(UV * size); float d = distance(px, area.xy), off = 0.;
	if (d < area.z) off = floor(sin(px.y * .45 + tm * 2.6) * 1.3 + sin(px.y * .17 - tm * 1.7) * .9 + .5) * step(d, area.z - 4.);
	vec2 at = vec2(px.x + off, px.y);
	if (hit > 0. && d < area.z - 4.) {      // 퍼지는 둥근 물결에 달이 깨진다
		vec2 n = (px - area.xy) / max(d, 1.); float w = sin(d * .34 - hit * 15.) * exp(-abs(d - hit * 150.) / 46.) * clamp(hit * 8., 0., 1.);
		at += floor(n * w * 11. + .5);
	}
	vec3 c = texture(TEXTURE, (at + .5) / size).rgb;
	if (d < area.z) { float l = dot(c, vec3(.33)); if (l > .55 && hash(px + floor(tm * 5.) * 7.) > .93) c = min(c * 1.35 + .1, vec3(1.)); }
	else if (c.r > c.b + .22) c *= .90 + .14 * hash(floor(px / 22.) + floor(tm * 7.));
	COLOR = vec4(c, 1.);
}
