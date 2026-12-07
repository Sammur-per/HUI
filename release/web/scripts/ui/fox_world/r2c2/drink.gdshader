shader_type canvas_item;
uniform sampler2D line_texture;
uniform sampler2D mask_texture;
uniform float color_strength=.12;
uniform vec2 ear_anchor=vec2(.59,.27);
uniform float ear_turn=0.;
uniform float tail_sway=0.;
uniform float breath=0.;
uniform float opacity=1.;
uniform float lower_head=0.;
uniform float lap=0.;
void fragment(){
    vec2 p=UV;
    vec2 head=(p-vec2(.79,.66))/vec2(.15,.24);
    vec2 jaw=(p-vec2(.855,.79))/vec2(.082,.13);
    // Lift the neck on entry/exit; flex only the muzzle through four laps.
    p.y-=lower_head*.042*exp(-dot(head,head))+lap*.031*exp(-dot(jaw,jaw));
    p.x-=lap*.012*exp(-dot(jaw,jaw));
    vec2 ear=(p-ear_anchor)/vec2(.068,.12);
    vec2 tail=(p-vec2(.34,.78))/vec2(.13,.12);
    vec2 ribs=(p-vec2(.52,.65))/vec2(.14,.16);
    p.x-=ear_turn*exp(-dot(ear,ear));
    p.y-=tail_sway*exp(-dot(tail,tail))+breath*exp(-dot(ribs,ribs));
    vec4 c=texture(TEXTURE,p), l=texture(line_texture,p);
    float t=color_strength*texture(mask_texture,p).a;
    float a=mix(l.a,c.a,t);
    COLOR=vec4(mix(l.rgb*l.a,c.rgb*c.a,t)/max(a,.00001),a*opacity);
}
