shader_type canvas_item;
uniform float reveal = 1.1;
uniform float chroma : hint_range(0.0,1.0) = 0.0;
uniform float wind = 0.0;
varying vec4 tint;
void vertex() {
 tint=COLOR;
 VERTEX.x += sin(TIME*0.65+UV.y*6.0)*wind*(1.0-UV.y);
}
void fragment() {
 vec4 src=texture(TEXTURE,UV);
 float luminance=dot(src.rgb,vec3(0.299,0.587,0.114));
 float line=smoothstep(0.035,0.47,1.0-luminance);
 float pen=1.0-smoothstep(reveal-0.035,reveal+0.035,UV.y+sin(UV.x*39.0)*0.012);
 vec3 ink=mix(vec3(0.53,0.45,0.35),src.rgb,chroma);
 COLOR=vec4(ink,src.a*src.a*line*pen)*tint;
}
