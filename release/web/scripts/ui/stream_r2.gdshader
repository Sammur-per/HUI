shader_type canvas_item;
uniform float phase = 0.0;
uniform vec2 touch_uv = vec2(0.64,0.5);
uniform float touch_age = -1.0;
uniform vec2 stone_uv = vec2(0.38,0.48);
uniform float bank_detail_strength : hint_range(0.0,1.0) = 0.7;
uniform float bank_moisture : hint_range(0.0,1.0) = 0.55;
uniform float flow_strength : hint_range(0.0,1.0) = 0.65;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float wash(vec2 p){return 0.57*noise(p)+0.28*noise(p*2.07)+0.15*noise(p*4.13);}
// Spatially periodic advection: translate coherent streaks, do not pulse a full wash.
float flow_noise(vec2 p,float period){
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    float a=hash(vec2(mod(i.x,period),i.y));
    float b=hash(vec2(mod(i.x+1.0,period),i.y));
    float c=hash(vec2(mod(i.x,period),i.y+1.0));
    float e=hash(vec2(mod(i.x+1.0,period),i.y+1.0));
    return mix(mix(a,b,f.x),mix(c,e,f.x),f.y);
}
float bank_center(float x){return 0.50+0.10*sin(x*6.28318)+0.04*sin(x*12.56636+0.3);}
void fragment(){
    vec2 uv=UV;
    float d=abs(uv.y-bank_center(uv.x));
    float width=0.23+0.02*sin(uv.x*6.28318);
    // Exactly the Final macro mask: shoreline art never changes interaction topology.
    float mask=1.0-smoothstep(width-0.015,width+0.014,d);
    float pigment=wash(uv*vec2(23.0,17.0));
    float paper=noise(uv*vec2(500.0,370.0));
    float pools=wash(uv*vec2(5.0,8.0));
    vec3 color=mix(vec3(0.65,0.74,0.71),vec3(0.70,0.78,0.74),pools);
    color+=(pigment-0.5)*0.018+(paper-0.5)*0.006;
    float moving_u=uv.x-phase/6.28318530718;
    float bend=sin(moving_u*12.56637061436+uv.y*9.0)*0.42;
    float broad=flow_noise(vec2(moving_u*4.0,uv.y*43.0+bend),4.0);
    float fine=flow_noise(vec2(moving_u*8.0,uv.y*81.0+bend*1.5),8.0);
    float glints=smoothstep(0.56,0.88,broad*0.7+fine*0.3)*0.042;
    color+=glints*flow_strength;
    // Wet-earth feathering and sparse mineral mottles remain INSIDE the mask.
    float inner_edge=width-0.038+(noise(uv*vec2(83.0,43.0))-0.5)*0.034*bank_detail_strength;
    float shore=smoothstep(inner_edge,inner_edge+0.027,d);
    vec3 bank=mix(vec3(0.69,0.68,0.53),vec3(0.48,0.56,0.43),pigment);
    color=mix(color,bank,shore*(0.40+bank_moisture*0.30));
    float edge_position=width-0.008+(noise(uv*vec2(91.0,31.0))-0.5)*0.006;
    float ink=exp(-pow((d-edge_position)*220.0,2.0))*(0.6+0.4*pigment);
    color=mix(color,vec3(0.43,0.52,0.41),ink*0.22);
    vec2 stone_delta=uv-stone_uv;
    float wake=sin(stone_delta.y*142.0+sin(stone_delta.x*28.0-phase*2.0)*0.7);
    float downstream=smoothstep(-0.01,0.025,stone_delta.x)*exp(-max(stone_delta.x,0.0)*15.0);
    color+=smoothstep(0.95,1.0,wake)*exp(-abs(stone_delta.y)*31.0)*downstream*0.025;
    if(touch_age>=0.0 && touch_age<2.5){
        vec2 q=(uv-touch_uv)*vec2(1.0,0.72);
        float angle=atan(q.y,q.x);
        float radius=length(q)*(1.0+0.08*sin(angle*3.0+touch_age*1.3));
        float front=touch_age*0.11;
        float arc=0.75+0.25*cos(angle);
        float ring=exp(-pow((radius-front)*58.0,2.0))*arc;
        float fade=pow(max(0.0,1.0-touch_age/2.5),2.0)*smoothstep(0.0,0.12,touch_age);
        color+=ring*fade*0.16;
    }
    COLOR=vec4(color,mask*0.94);
}
