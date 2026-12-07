shader_type canvas_item;
uniform float phase = 0.0;
uniform vec2 touch_uv = vec2(0.64,0.5);
uniform float touch_age = -1.0;
float bank_center(float x) {return 0.50 + 0.10*sin(x*6.28318) + 0.04*sin(x*12.56636+0.3);}
void fragment(){
    vec2 uv=UV;
    float distance_to_center=abs(uv.y-bank_center(uv.x));
    float half_width=0.23+0.02*sin(uv.x*6.28318);
    float mask=1.0-smoothstep(half_width-0.015,half_width+0.014,distance_to_center);
    float shore=smoothstep(half_width-0.04,half_width-0.005,distance_to_center);
    float grain=sin(uv.x*721.0+sin(uv.y*361.0))*sin(uv.y*577.0)*0.012;
    float wave=sin(uv.y*91.0 + sin(uv.x*14.0-phase*2.0)*1.4 + sin(uv.x*27.0+phase)*0.45);
    float segments=smoothstep(-0.2,0.65,sin(uv.x*37.0+uv.y*18.0-phase*3.0));
    float glint=smoothstep(0.94,0.999,wave)*0.11*segments;
    vec3 water=mix(vec3(0.57,0.69,0.66),vec3(0.75,0.81,0.73),uv.y)+grain+glint;
    // Distorted, softly fading local rings near a stone; independent of tile edges.
    vec2 stone_delta=(uv-vec2(0.38,0.48))*vec2(1.0,0.62);
    float radius=length(stone_delta);
    float ring=sin(radius*115.0-phase*3.0+sin(atan(stone_delta.y,stone_delta.x)*3.0)*0.3);
    water+=smoothstep(0.93,1.0,ring)*exp(-radius*12.0)*0.13;
    if(touch_age>=0.0 && touch_age<2.5){
        float d=length((uv-touch_uv)*vec2(1.0,0.62));
        float touch=exp(-pow((d-touch_age*0.12)*75.0,2.0))*(1.0-touch_age/2.5);
        water+=touch*0.23;
    }
    water=mix(water,vec3(0.56,0.57,0.43),shore*0.85);
    COLOR=vec4(water,mask*0.94);
}
