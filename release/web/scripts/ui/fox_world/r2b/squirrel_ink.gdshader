shader_type canvas_item;
uniform sampler2D line_texture;
uniform sampler2D mask_texture;

uniform float chew=0.;
uniform float twitch=0.;
uniform float spring=0.;
void fragment(){
	vec2 p=UV;
	vec2 muzzle=(p-vec2(.72,.58))/vec2(.14,.16);
	vec2 tail=(p-vec2(.31,.54))/vec2(.20,.24);
	p.y-=chew*exp(-dot(muzzle,muzzle))+twitch*exp(-dot(tail,tail));
	p.y+=spring*(.92-p.y)*smoothstep(.28,.88,p.x);
	vec4 c=texture(TEXTURE,p), l=texture(line_texture,p);
	float a=texture(mask_texture,p).a;
	vec3 paint=mix(c.rgb,l.rgb,l.a*.34);
	COLOR=vec4(paint,a);
}
