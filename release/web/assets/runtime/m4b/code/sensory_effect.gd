extends Node2D
@export var effect_kind := "sound_wave"
@export var strength := 1.0
@export var direction := Vector2.RIGHT
var phase := 0.0
var active := true
func trigger(at: Vector2 = Vector2.ZERO) -> void:
 position=at
 phase=0.0
 active=true
func _process(delta: float) -> void:
 if active:
  phase+=delta
  queue_redraw()
func _draw() -> void:
 var ink:=Color("a4ad91")
 if effect_kind in ["sound_wave","ripple","focus"]:
  for i in range(3):
   var t:=fmod(phase*0.45+float(i)/3.0,1.0)
   var tint:=Color(ink, (1.0-t)*0.45*strength)
   draw_arc(Vector2.ZERO,8+t*75,0,TAU,64,tint,1.2,true)
 elif effect_kind in ["scent_flow","wind"]:
  draw_set_transform(Vector2.ZERO,direction.angle())
  for n in range(4):
   var points:=PackedVector2Array()
   for i in range(30):
    var x:=float(i)*5
    points.append(Vector2(x,sin(x*0.025-phase*1.4+n)*9+n*12))
   draw_polyline(points,Color("b99351") if effect_kind=="scent_flow" else Color(ink,0.45),1.2,true)
  for n in range(8):
   var x:=fmod(float(n)*23+phase*25,150)
   draw_circle(Vector2(x,sin(x*0.025-phase)*9+float(n%4)*12),1.2,Color(ink,0.5))
 elif effect_kind=="light_rays":
  for n in range(4):
   var x:=float(n)*55
   draw_colored_polygon(PackedVector2Array([Vector2(x,-80),Vector2(x+12,-80),Vector2(x+115,150),Vector2(x+40,150)]),Color(0.95,0.89,0.66,0.045*strength))
 elif effect_kind=="mist":
  for n in range(8):
   draw_circle(Vector2(sin(phase*0.17+n)*35+n*32,cos(n*2.3)*18),46,Color(0.88,0.90,0.81,0.035*strength))
 elif effect_kind=="rain":
  for n in range(38):
   var p:=Vector2(fmod(float(n)*37,260),fmod(float(n)*43+phase*150,190)-95)
   draw_line(p,p+Vector2(-4,12),Color(0.60,0.70,0.67,0.25*strength),1,true)
 else:
  for n in range(14):
   var p:=Vector2(sin(float(n)*3.3+phase*0.4)*90+phase*6,fmod(float(n)*17+phase*13,140)-70)
   if effect_kind=="falling_leaves":
    draw_set_transform(p,sin(phase+n)*0.6)
    draw_colored_polygon(PackedVector2Array([Vector2(-4,0),Vector2(0,-2),Vector2(5,0),Vector2(0,2)]),Color("b7a16c"))
   else:draw_circle(p,1.1,Color(0.82,0.73,0.43,0.45))
  draw_set_transform(Vector2.ZERO)
