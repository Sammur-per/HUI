shader_type canvas_item;
uniform vec2 map_size = vec2(2560.0, 1440.0);
uniform vec2 awakening_center = vec2(480.0, 1050.0);
float h(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p) {
    vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
    return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);
}
void fragment() {
    vec2 p=UV*map_size;
    float opening=exp(-dot((p-awakening_center)/vec2(650.0,420.0),(p-awakening_center)/vec2(650.0,420.0)));
    float depth=(1.0-smoothstep(130.0,900.0,p.y))*smoothstep(450.0,1700.0,p.x);
    float wash=n(p*.009)*.65+n(p*.023)*.35;
    vec3 color=mix(vec3(.66,.73,.54),vec3(.48,.59,.47),depth*.75);
    float alpha=(.21+depth*.24+(wash-.5)*.07)*(1.0-opening*.88);
    COLOR=vec4(color,alpha);
}
