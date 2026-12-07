shader_type canvas_item;
#include "res://scenes/fox_world/seven/environmental_wind.gdshaderinc"
uniform sampler2D line_texture : filter_linear;
uniform sampler2D mask_texture : filter_linear;
uniform float color_strength=0.;
uniform float response=0.;
varying vec2 foot;
void vertex(){foot=MODEL_MATRIX[3].xy;}
void fragment(){
	vec2 uv=UV;
	float crown=(1.-smoothstep(.28,.68,uv.y))*smoothstep(0.,.12,uv.x)*(1.-smoothstep(.89,1.,uv.x));
	uv.x+=.012*response*crown*wind_wave(foot+UV*40.,TIME);
	vec4 original=texture(TEXTURE,uv);
	float m=texture(mask_texture,uv).r;
	float t=smoothstep(0.,.4,color_strength);
	float pigment=mix(t*t,t*(2.-t),m);
	COLOR=vec4(mix(texture(line_texture,uv).rgb,original.rgb,pigment),original.a);
}
