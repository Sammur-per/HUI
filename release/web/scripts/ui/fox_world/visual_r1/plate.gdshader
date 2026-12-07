shader_type canvas_item;
uniform sampler2D line_texture : filter_linear_mipmap;
uniform sampler2D mask_texture : filter_linear_mipmap;
uniform float color_strength = 0.0;
uniform bool knowledge_complete = false;
uniform vec2 fox_uv = vec2(-10.0);
uniform vec2 texture_size = vec2(256.0);
uniform float foot_v = .90625;
uniform float reveal = 0.0;
uniform vec2 reveal_radius = vec2(75.,90.);
uniform float pigment_gain = 1.95;
uniform float chroma = 1.19;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 c=texture(TEXTURE,UV), l=texture(line_texture,UV);
 vec3 paper=vec3(.949,.921,.849);
 vec3 ink=mix(paper,l.rgb,l.a);
 float value=dot(c.rgb,vec3(.299,.587,.114));
 vec3 pigment=clamp(vec3(value)+(c.rgb-value)*chroma-(1.-value)*.075,0.,1.);
 float structure=smoothstep(.03,.21,length(c.rgb-paper));
 float weight=clamp(color_strength*pigment_gain,0.,1.)*mix(.35,1.,structure);
 vec3 paint=mix(pigment,l.rgb,l.a*(knowledge_complete?.43:.34));
 float canopy=1.-smoothstep(foot_v-.10,foot_v-.025,UV.y);
 float hole=1.-smoothstep(.35,1.,length((UV-fox_uv)*texture_size/reveal_radius));
 COLOR=vec4(mix(ink,paint,weight),texture(mask_texture,UV).a*(1.-hole*canopy*reveal*.64))*tint;
}
