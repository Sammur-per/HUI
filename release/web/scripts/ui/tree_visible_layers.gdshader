shader_type canvas_item;
uniform sampler2D canopy_main : filter_linear_mipmap;
uniform sampler2D canopy_detail : filter_linear_mipmap;
void fragment(){
    // Visible partitions are exclusive at native resolution. Sum BEFORE alpha-over,
    // avoiding dark seams from filtering separate overlapping sprites.
    vec4 combined=texture(TEXTURE,UV)+texture(canopy_main,UV)+texture(canopy_detail,UV);
    COLOR=clamp(combined,vec4(0.0),vec4(1.0));
}
