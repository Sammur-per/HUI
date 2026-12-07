shader_type canvas_item;
uniform sampler2D line_texture : filter_linear_mipmap;
uniform sampler2D mask_texture : filter_linear_mipmap;
uniform float color_strength : hint_range(0.0,1.0) = .65;
uniform vec2 fox_uv = vec2(-10.0);
uniform vec2 texture_size = vec2(256.0);
uniform float foot_v = .90625;
uniform float reveal = 0.0;
uniform vec2 reveal_radius = vec2(75.0,90.0);
varying vec4 instance_tint;
void vertex(){instance_tint=COLOR;}
void fragment(){
    vec4 c=texture(TEXTURE,UV),l=texture(line_texture,UV);
    float t=clamp(color_strength/.65,0.0,1.0);
    vec3 paper=vec3(.949,.921,.849);
    vec3 line_rgb=mix(paper,l.rgb,l.a);
    vec3 color_rgb=mix(paper,c.rgb,.76);
    color_rgb=mix(color_rgb,l.rgb,l.a*.28);
    // Paper-filled subject silhouette prevents distant shrubs showing through trunks.
    // Initial appearance uses the real line layer, not desaturation of the colour image.
    float a=texture(mask_texture,UV).a;
    vec3 rgb=mix(line_rgb,color_rgb,t);
    float canopy=1.0-smoothstep(foot_v-.10,foot_v-.025,UV.y);
    float hole=1.0-smoothstep(.35,1.0,length((UV-fox_uv)*texture_size/reveal_radius));
    COLOR=vec4(rgb,a*(1.0-hole*canopy*reveal*.64))*instance_tint;
}
