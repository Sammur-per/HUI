shader_type canvas_item;
uniform float paper_coverage=1.;
uniform float edge_feather_px=0.;
uniform sampler2D biome_texture : filter_linear;
uniform sampler2D progress_texture : filter_linear;
uniform vec2 map_size=vec2(2560.0,1440.0);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
uniform float earth_pigment = 1.0;
void fragment(){
 vec2 p=UV*map_size;
 vec4 biome=texture(biome_texture,UV);
 vec4 evidence=texture(progress_texture,UV);
 // R stores deduplicated, actual accepted fox movement. G/B/A remain zero.
 // Perception/contact/knowledge are separate per-object state; never ground fog.
 float trace=min(evidence.r*earth_pigment,1.0);
 vec3 paper=vec3(.949,.921,.849);
 float fiber=(hash(floor(p))-.5)*.009;
 vec3 rgb=paper+fiber;
 // Tiny irregular soil strokes, not soft brown discs or an emissive track.
 vec2 cell=floor(p/vec2(15.0,12.0));
 vec2 local=fract(p/vec2(15.0,12.0));
 float seed=hash(cell);
 vec2 grain_center=vec2(.18+.64*hash(cell+vec2(7.1,3.4)),.15+.7*hash(cell+vec2(2.6,8.3)));
 vec2 dp=(local-grain_center)*vec2(15.0,12.0);
 float angle=(hash(cell+vec2(8.0,4.0))-.5)*3.14;
 dp=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*dp;
 float stroke=(1.0-smoothstep(.45,1.05,length(dp/vec2(1.0+1.7*seed,.6))))*step(.4,seed);
 float soil=biome.r*trace*(.035+.65*stroke);
 float grass=biome.g*trace*.09;
 float moss=biome.b*trace*.08;
 rgb=mix(rgb,vec3(.82,.77,.64),soil);
 rgb=mix(rgb,vec3(.72,.77,.54),grass);
 rgb=mix(rgb,vec3(.57,.64,.43),moss);
 float speck=(hash(floor(p/2.3))-.5)*.018*biome.r*trace;
 rgb+=speck;
 // Faint contour fragments in the initial state, continuous world coordinates.
 float contour=length(vec2(dFdx(biome.g),dFdy(biome.g)));
 rgb-=vec3(.25,.24,.16)*min(.09,contour*.8)*.22;
 rgb=mix(rgb,paper+fiber,smoothstep(.3,.7,biome.a));
 vec2 margin=min(UV,1.-UV)*vec2(2560.,1440.);
 float edge=edge_feather_px>0.?smoothstep(0.,edge_feather_px,min(margin.x,margin.y)):1.;
 COLOR=vec4(rgb,edge*mix(paper_coverage,1.,max(trace*stroke,biome.a)));
}
