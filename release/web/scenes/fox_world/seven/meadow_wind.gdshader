shader_type canvas_item;
#include "res://scenes/fox_world/seven/environmental_wind.gdshaderinc"
void vertex(){
	vec2 foot=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
	float bend=UV.y*UV.y*wind_wave(foot,TIME);
	VERTEX+=vec2(2.7,.42)*bend;
}
