shader_type canvas_item;
render_mode unshaded, blend_add;

// 계곡 물속 빛: 곧은 띠 대신 물결무늬 빛그물(코스틱)과 아주 흐린 비스듬한 빛줄기.
uniform float elapsed = -1.0;
uniform vec2 source_pixels = vec2(781.0,945.0);
uniform float seed_offset = 0.0;
uniform float sun_shear = 0.0;
uniform float light_intensity : hint_range(0.0,2.0) = 1.0;
uniform vec4 light_tint : source_color = vec4(0.62,0.95,0.90,1.0);
float hash2(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7)) + seed_offset) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 c=floor(p);
    vec2 f=fract(p);
    vec2 u=f*f*(3.0-2.0*f);
    return mix(mix(hash2(c),hash2(c+vec2(1.0,0.0)),u.x),
               mix(hash2(c+vec2(0.0,1.0)),hash2(c+vec2(1.0,1.0)),u.x),u.y);
}
void fragment() {
    float t=elapsed<0.0?TIME:elapsed;
    vec2 px=floor(UV*source_pixels)+0.5;
    vec2 p=px/100.0;
    float depth=px.y/source_pixels.y;
    // 빛그물: 굽이치는 가는 선들이 천천히 흔들리며 깊을수록 사라진다.
    float w=noise2(p*vec2(2.1,2.6)+vec2(t*0.05,t*0.03));
    float c=noise2(p*vec2(2.1,2.6)+vec2(w*2.2-t*0.04,w*2.2+t*0.06));
    float web=pow(1.0-abs(c*2.0-1.0),9.0);
    float web_fade=pow(max(1.0-depth/0.55,0.0),1.4);
    // 흐린 빛줄기: 비스듬하게 넓고 부드럽게, 매우 약하게.
    float x=p.x-(0.45+sun_shear)*px.y/100.0;
    float beam=pow(0.5+0.5*sin(x*2.3+noise2(vec2(x*0.8,t*0.04))*3.0+t*0.05),5.0);
    float beam_fade=pow(max(1.0-depth/0.75,0.0),1.6);
    float entrance=smoothstep(0.0,0.015,depth);
    float alpha=(web*web_fade*0.20+beam*beam_fade*0.07)*entrance*light_intensity;
    COLOR=vec4(light_tint.rgb,clamp(alpha,0.0,0.24));
}
