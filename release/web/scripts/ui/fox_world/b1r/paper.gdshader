shader_type canvas_item;
uniform vec2 canvas_size = vec2(2560.0, 1440.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
void fragment() {
    vec2 p=UV*canvas_size;
    float grain=(hash(floor(p))-.5)*.011;
    float fiber=step(.987,hash(floor(p/vec2(3.0,1.0))))*.007;
    COLOR=vec4(vec3(.949,.921,.849)+grain-fiber,1.0);
}
