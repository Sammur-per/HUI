shader_type canvas_item;
uniform sampler2D line_texture : filter_linear_mipmap;
uniform sampler2D mask_texture : filter_linear_mipmap;
uniform float color_strength = 0.;
uniform bool strong_pigment = true;
uniform bool structural_reveal = true;
void fragment(){
	vec4 base=texture(TEXTURE,UV);
	vec3 line=texture(line_texture,UV).rgb;
	float density=texture(mask_texture,UV).r;
	float light=dot(base.rgb,vec3(.299,.587,.114));
	vec3 pigment=strong_pigment?clamp(vec3(light)+(base.rgb-light)*1.10,0.,1.):base.rgb;
	float t=clamp(color_strength/(strong_pigment?.40:.65),0.,1.);
	float sweep=structural_reveal?mix(t*t,t*(2.-t),smoothstep(.25,.74,density)):t;
	COLOR=vec4(mix(line,pigment,sweep),base.a);
}
