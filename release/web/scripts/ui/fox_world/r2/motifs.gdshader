shader_type canvas_item;
uniform sampler2D color_atlas : filter_linear_mipmap;
uniform sampler2D line_atlas : filter_linear_mipmap;
uniform sampler2D biome_texture : filter_linear;
uniform sampler2D progress_texture : filter_linear;
uniform vec2 map_size=vec2(2560.0,1440.0);
uniform int ground_stage=3;
uniform bool review_full=true;
uniform vec2 focus_world=vec2(1190.0,880.0);
varying vec2 world_p;
varying vec4 motif_meta;
void vertex(){world_p=VERTEX;motif_meta=COLOR;}
float focus_at(vec2 extent){return 1.0-smoothstep(.55,1.0,length((world_p-focus_world)/extent));}
void fragment(){
 vec2 field_uv=world_p/map_size;
 float walked=texture(progress_texture,field_uv).r;
 float sense=ground_stage>=2?focus_at(vec2(410.0,240.0)):0.0;
 float knowing=ground_stage>=3?focus_at(vec2(260.0,155.0)):0.0;
 float stage=review_full?float(ground_stage):max(walked,max(sense*2.0,knowing*3.0));
 if(ground_stage==0){stage=0.0;}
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
