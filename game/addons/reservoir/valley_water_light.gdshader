shader_type canvas_item;
render_mode unshaded, blend_add;

// 계곡 물속 빛: 줄무늬나 무늬 없이, 수면 근처만 아주 은은하게 밝아지는 부드러운 빛.
uniform float elapsed = -1.0;
uniform vec2 source_pixels = vec2(781.0,945.0);
uniform float seed_offset = 0.0;
uniform float sun_shear = 0.0;
uniform float light_intensity : hint_range(0.0,2.0) = 1.0;
uniform vec4 light_tint : source_color = vec4(0.62,0.95,0.90,1.0);
void fragment() {
    float depth=UV.y;
    float glow=pow(max(1.0-depth/0.5,0.0),2.0);
    float alpha=glow*smoothstep(0.0,0.02,depth)*light_intensity*0.07;
    COLOR=vec4(light_tint.rgb,clamp(alpha,0.0,0.1));
}
