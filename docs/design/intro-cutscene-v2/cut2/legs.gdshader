shader_type canvas_item;
// 다리: 물 높이(level)보다 낮은 자리는 물빛으로 물들고 일렁인다. 수면이 닿는 곳에 밝은 선
uniform sampler2D height : filter_nearest;
uniform float level = 0.;
uniform float bright = 1.;
uniform float tm = 0.;
uniform vec3 tint = vec3(1.);        // 장면 빛
uniform vec3 wet_mul = vec3(.40, .82, .90);
uniform vec3 wet_add = vec3(.02, .15, .19);
void fragment(){
	vec2 size = vec2(360., 640.); vec2 px = floor(UV * size); float q = floor(tm * 12.) / 12.;
	vec4 c = texture(TEXTURE, UV);
	float h = texture(height, UV).r, lv = level + .006 * sin(px.x * .35 + q * 5.);
	if (level > 0. && h < lv) {
		vec4 s = texture(TEXTURE, (vec2(clamp(px.x + floor(sin(px.y * .17 + q * 3.2) * 1.5 + .5), 0., 359.), px.y) + .5) / size);
		if (s.a > .5) c.rgb = s.rgb;
		float k = clamp((lv - h) * 5., .35, 1.);
		c.rgb = mix(c.rgb, c.rgb * wet_mul + wet_add, k);
	}
	// 수면이 닿는 선: 바로 옆 도트는 아직 물 밖일 때
	if (level > .01 && h < lv) {
		float hn = 0.;
		for (int i = 0; i < 4; i++) {
			vec2 u = (px + vec2(i == 0 ? 2. : i == 1 ? -2. : 0., i == 2 ? 2. : i == 3 ? -2. : 0.) + .5) / size;
			if (texture(TEXTURE, u).a > .5) hn = max(hn, texture(height, u).r);
		}
		if (hn >= lv) c.rgb = vec3(.82, .98, .96);
	}
	COLOR = vec4(c.rgb * bright * tint, c.a);
}
