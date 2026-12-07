shader_type canvas_item;
uniform sampler2D line_texture;
uniform sampler2D mask_texture;
uniform float color_strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 color_layer = texture(TEXTURE, UV);
    vec4 line_layer = texture(line_texture, UV);
    float amount = color_strength * texture(mask_texture, UV).a;
    float alpha = mix(line_layer.a, color_layer.a, amount);
    vec3 premultiplied = mix(line_layer.rgb * line_layer.a, color_layer.rgb * color_layer.a, amount);
    COLOR = vec4(premultiplied / max(alpha, 0.0001), alpha);
}
