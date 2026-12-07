shader_type canvas_item;
uniform float phase = 0.0;
void fragment() {
    // Integer spatial harmonics and periodic phase: same value and derivative at
    // u=0/1 and phase=0/TAU. This overlay does not reuse the unsuitable source tile.
    float tau = 6.28318530718;
    float bend = 0.12 * sin(tau * UV.x * 2.0 + phase);
    float flow = sin(tau * (UV.y * 4.0 + bend) - phase);
    float crest = smoothstep(0.94, 0.995, flow);
    COLOR = vec4(mix(vec3(0.62,0.72,0.70), vec3(0.90,0.92,0.84), crest), 0.82);
}
