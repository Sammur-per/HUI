shader_type canvas_item;
render_mode blend_premul_alpha;
// Presentation only. The original R3 shader, source viewport and hit mask are unchanged.
uniform float color_strength : hint_range(0.0,1.0) = .65;
uniform float water_pigment = 1.0;
void fragment(){
    vec4 original=texture(TEXTURE,UV);
    float center=.50+.10*sin(UV.x*6.2831853)+.04*sin(UV.x*12.5663706+.3);
    float width=.23+.02*sin(UV.x*6.2831853);
    float distance=abs(UV.y-center);
    float edge=1.0-smoothstep(.0015,.0055,abs(distance-width));
    float bank_alpha=edge*.42;
    vec4 ink=vec4(vec3(.36,.43,.39)*bank_alpha,bank_alpha);
    COLOR=mix(ink,original,min(color_strength*water_pigment,1.0));
}
