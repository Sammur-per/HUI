extends Node2D
@export var night:=false
@export var width:=1280.0
func _ready() -> void:queue_redraw()
func _draw() -> void:
 var sun_color:=Color("dad8bc") if night else Color("e9d9a6")
 draw_circle(Vector2(width*.8,85),32,sun_color)
 for layer in range(3):
  var points:=PackedVector2Array([Vector2(0,360)])
  for x in range(0,int(width)+20,20):
   var y:=200+layer*42+sin(float(x)*.004+layer)*24+sin(float(x)*.009+layer*3)*11
   points.append(Vector2(x,y))
  points.append(Vector2(width,360))
  draw_colored_polygon(points,Color(.53,.61,.50,.10+layer*.04))
 if night:
  for i in range(24):draw_circle(Vector2(fmod(float(i)*173,width),24+fmod(float(i)*43,150)),1,Color(.89,.85,.67,.65))
