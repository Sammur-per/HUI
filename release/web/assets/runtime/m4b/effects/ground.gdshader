shader_type canvas_item;
uniform vec2 world_origin=vec2(0.0);
uniform vec2 tile_size=vec2(256.0);
uniform float ground_type=0.0;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){vec2 p=world_origin+UV*tile_size;float wash=n(p*0.018);float grain=n(p*0.55);
vec3 base=vec3(0.91,0.87,0.75);if(ground_type>0.5)base=vec3(0.70,0.75,0.57);if(ground_type>1.5)base=vec3(0.69,0.68,0.56);if(ground_type>2.5)base=vec3(0.75,0.77,0.65);
COLOR=vec4(base+(wash-.5)*.07+(grain-.5)*.014,1.0);}
