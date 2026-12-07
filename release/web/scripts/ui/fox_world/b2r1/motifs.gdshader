shader_type canvas_item;
uniform sampler2D color_atlas : filter_linear_mipmap;
uniform sampler2D line_atlas : filter_linear_mipmap;
uniform sampler2D biome_texture : filter_linear;
uniform sampler2D progress_texture : filter_linear;
uniform vec2 map_size=vec2(2560.0,1440.0);
varying vec2 world_p;
varying vec4 motif_meta;
void vertex(){world_p=VERTEX;motif_meta=COLOR;}
void fragment(){
 vec2 field_uv=world_p/map_size;
 vec4 biome=texture(biome_texture,field_uv);
 vec4 evidence=texture(progress_texture,field_uv);
 // R is the real accepted movement field; G/B/A stay zero, objects own other evidence.
 // Tiny visible glyphs reveal only on the path; original object sprites carry the other three kinds.
 float stage=evidence.r*1.8;
 float minimum=motif_meta.r*3.0;
 float available=.028+smoothstep(minimum-.3,minimum+.1,stage)*.972;
 vec4 c=texture(color_atlas,UV),l=texture(line_atlas,UV);
 float t=clamp(stage/3.0,0.0,1.0);
 float a=mix(l.a,c.a,t);
 vec3 rgb=mix(l.rgb*l.a,c.rgb*c.a,t)/max(a,.00001);
 rgb=mix(vec3(.949,.921,.849),rgb,.84);
 float land=1.0-smoothstep(.3,.65,texture(biome_texture,field_uv).a);
 COLOR=vec4(rgb,a*motif_meta.a*available*land);
}
