shader_type canvas_item;
// 달 앞 실루엣: 몸은 어두운 남색으로 눌러 제 색을 조금만 남기고, 가장자리 한 도트는 달빛, 왼쪽(등불 쪽)은 등불빛
uniform float amount = .80;
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	if (c.a < .5) COLOR = vec4(0.);
	else {
		vec2 px = TEXTURE_PIXEL_SIZE; float l = dot(c.rgb, vec3(.33));
		float up = min(texture(TEXTURE, UV + vec2(0., -px.y)).a, texture(TEXTURE, UV + vec2(px.x, -px.y)).a), lf = min(texture(TEXTURE, UV + vec2(-px.x, 0.)).a, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a), rt = texture(TEXTURE, UV + vec2(px.x, 0.)).a;
		vec3 s = mix(vec3(.040, .055, .13), vec3(.13, .17, .33), l); s = mix(c.rgb * vec3(.42, .50, .78), s, amount);
		if (up < .5 || rt < .5) s = vec3(.74, .86, 1.); if (lf < .5) s = vec3(1., .72, .36);
		COLOR = vec4(s, 1.);
	}
}
