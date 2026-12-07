extends Node2D
## A flattened ground shadow anchors the upright specimen at its physical foot.
var span := 24.0
func _draw()->void:
	for band in 3:
		var poly:=PackedVector2Array()
		var width:=span*(1.-band*.2)
		for step in 24:
			var a:=TAU*step/24.
			poly.append(Vector2(cos(a)*width+width*.23,sin(a)*width*.24+cos(a)*width*.08))
		draw_colored_polygon(poly,Color(.29,.26,.18,.035+band*.012))
