shader_type canvas_item;
uniform sampler2D motion : filter_linear, repeat_disable;
void fragment() {
	vec3 m = texture(motion, UV).rgb;
	vec2 source_pixel = 1.0 / vec2(2172.0, 724.0);
	vec2 p = UV / source_pixel;
	vec2 offset = vec2(0.0);
	if (m.r > 0.0) {
	float gust = 0.52 + 0.36 * sin(TIME * 0.42 - p.x * 0.009 + p.y * 0.005);
	float sway = sin(TIME * 1.72 - p.x * 0.021 + p.y * 0.014);
	offset = vec2(sway, sway * 0.23) * gust * m.r;
	}
	float ripple = 0.0;
	if (m.g > 0.0) {
	float downstream = dot(p, vec2(-0.65,0.76));
	ripple = sin(downstream * 0.24 - TIME * 2.5 + sin(p.x * 0.09));
	offset += vec2(-0.45, 0.85) * ripple * m.g;
	}
	if (m.b > 0.0) offset.y += m.b * sin(p.y * 0.35 - TIME * 3.7) * 0.65;
	vec4 art = texture(TEXTURE, UV + offset * source_pixel);
	art.rgb += m.g * 0.025 * smoothstep(0.72, 1.0, ripple);
	COLOR = art;
}
