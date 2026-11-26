shader_type canvas_item;
varying vec4 tint;
void vertex() { tint=COLOR; }
float patch(vec2 p,vec4 area) { return 1.0-smoothstep(0.70,1.0,length((p-area.xy)/area.zw)); }
void fragment() {
 vec4 src=texture(TEXTURE,UV);
 vec2 pixel=UV*vec2(1672.0,941.0);
 float mask=0.0;
 mask=max(mask,patch(pixel,vec4(669.0,117.0,46.0,28.0)));
 mask=max(mask,patch(pixel,vec4(1107.0,170.0,37.0,18.0)));
 mask=max(mask,patch(pixel,vec4(637.0,294.0,19.0,28.0)));
 mask=max(mask,patch(pixel,vec4(1054.0,319.0,24.0,29.0)));
 mask=max(mask,patch(pixel,vec4(751.0,548.0,23.0,20.0)));
 mask=max(mask,patch(pixel,vec4(954.0,710.0,26.0,24.0)));
 vec3 paper=vec3(0.945098,0.901961,0.807843);
 vec3 delta=src.rgb-vec3(0.965,0.900,0.800);
 float grey=dot(delta,vec3(0.299,0.587,0.114));
 vec3 ink=mix(vec3(grey),delta,mask*0.72);
 float radius=length(pixel-vec2(835.0,474.0));
 float phase=floor(pixel.x/180.0)*1.71+floor(pixel.y/160.0)*2.31;
 float pulse=0.80+0.20*sin(TIME*0.95+phase);
 ink*=mix(1.0,pulse,smoothstep(520.0,610.0,radius));
 vec2 border=min(UV,vec2(1.0)-UV);
 float blend=smoothstep(0.0,0.045,min(border.x,border.y));
 COLOR=vec4(paper+ink*blend,src.a)*tint;
}
