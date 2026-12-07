extends Node2D
var points:=PackedVector2Array()
func append_world(point:Vector2)->void:
	points.append(point)
	queue_redraw()

const LITTER = preload("res://assets/runtime/m4b/props/leaf_scatter/color.png")
func _draw()->void:
	for point in points:
		var key:=absi(hash(Vector2i(point)))
		if key%7==0:continue
		var offset:=Vector2(key%9-4,(key/9)%7-3)
		var width:=9.+key%14
		draw_texture_rect(LITTER,Rect2(point+offset-Vector2(width*.5,width*.2),Vector2(width,width*.62)),false,Color(.89,.83,.66,.68))
