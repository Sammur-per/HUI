shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float softness : hint_range(0.,1.) = 0.;
void fragment(){
	float peripheral = smoothstep(.12,.62,distance(SCREEN_UV,vec2(.5,.54)));
	COLOR = vec4(textureLod(screen, SCREEN_UV, softness*(.8+1.6*peripheral)).rgb,1.);
}
