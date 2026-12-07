shader_type canvas_item;
uniform float amplitude=2.0;
uniform float speed=1.0;
void vertex(){VERTEX.x+=sin(TIME*speed+UV.y*3.0)*amplitude*(1.0-UV.y)*(1.0-UV.y);}
