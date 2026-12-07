shader_type canvas_item;
uniform vec2 fox_uv = vec2(-10.0);
uniform vec2 texture_size = vec2(256.0);
uniform float foot_v = 0.90625;
uniform float reveal = 0.0;
uniform vec2 reveal_radius = vec2(75.0, 90.0);
varying vec4 instance_tint;
void vertex() { instance_tint = COLOR; }
void fragment() {
    vec4 c = texture(TEXTURE, UV) * instance_tint;
    vec2 d = (UV - fox_uv) * texture_size / reveal_radius;
    float hole = 1.0 - smoothstep(0.35, 1.0, length(d));
    float canopy = 1.0 - smoothstep(foot_v - 0.10, foot_v - 0.025, UV.y);
    c.a *= 1.0 - hole * canopy * reveal * 0.64;
    COLOR = c;
}
