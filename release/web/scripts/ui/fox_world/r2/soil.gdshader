shader_type canvas_item;
uniform sampler2D biome_texture : filter_linear;
uniform sampler2D progress_texture : filter_linear;
uniform vec2 map_size=vec2(2560.0,1440.0);
uniform int ground_stage=3;
uniform bool review_full=true;
uniform vec2 focus_world=vec2(1190.0,880.0);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float focus_at(vec2 p,vec2 extent){return 1.0-smoothstep(.55,1.0,length((p-focus_world)/extent));}
void fragment(){
 vec2 p=UV*map_size;
 vec4 biome=texture(biome_texture,UV);
 float walked=texture(progress_texture,UV).r;
 float sense=ground_stage>=2?focus_at(p,vec2(410.0,240.0)):0.0;
 float knowing=ground_stage>=3?focus_at(p,vec2(260.0,155.0)):0.0;
 float stage=review_full?float(ground_stage):max(walked,max(sense*2.0,knowing*3.0));
 if(ground_stage==0){stage=0.0;}
 float trace=clamp(stage,0.0,1.0);
 float detail=clamp(stage-1.0,0.0,1.0);
 float full=clamp(stage-2.0,0.0,1.0);
 vec3 paper=vec3(.949,.921,.849);
 float fiber=(hash(floor(p))-.5)*.009;
 vec3 rgb=paper+fiber;
 float soil=biome.r*(.13*trace+.09*detail);
 float grass=biome.g*(.24*trace+.10*detail+.04*full);
 float moss=biome.b*(.08*trace+.17*detail+.05*full);
 rgb=mix(rgb,vec3(.82,.77,.64),soil);
 rgb=mix(rgb,vec3(.72,.77,.54),grass);
 rgb=mix(rgb,vec3(.57,.64,.43),moss);
 float speck=(hash(floor(p/2.3))-.5)*.018*biome.r*trace;
 rgb+=speck;
 // Faint contour fragments in the initial state, continuous world coordinates.
 float contour=length(vec2(dFdx(biome.g),dFdy(biome.g)));
 rgb-=vec3(.25,.24,.16)*min(.09,contour*.8)*(ground_stage==0?.22:.55);
 rgb=mix(rgb,paper+fiber,smoothstep(.3,.7,biome.a));
 COLOR=vec4(rgb,1.0);
}
