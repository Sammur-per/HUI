extends Control
## Shared L1 image inspection transform; no fabricated anatomy or invisible structures.
signal inspected
var texture:Texture2D
signal detail_requested
var detail_label:Button
var detail_uv:=Vector2(.5,.5)
func annotate(text:String, uv:Vector2)->void:
 detail_uv=uv
 detail_label=Button.new()
 detail_label.text=text
 detail_label.flat=true
 detail_label.add_theme_color_override("font_color",Color("#4d513c"))
 detail_label.pressed.connect(func():detail_requested.emit())
 add_child(detail_label)
 queue_redraw()
var magnification:=1.
var pan:=Vector2.ZERO
var mouse_drag:=false
var touches:Dictionary={}
func _ready()->void:
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
func image_rect()->Rect2:
 if texture==null:return Rect2()
 var fit:=minf(size.x*.82/texture.get_width(),size.y*.82/texture.get_height())
 var extent:=Vector2(texture.get_size())*fit*magnification
 return Rect2((size-extent)*.5+pan,extent)
func _draw()->void:
 if texture:
  var rect:=image_rect()
  draw_texture_rect(texture,rect,false)
  if detail_label:
   var point:=rect.position+rect.size*detail_uv
   var end:=point+Vector2(54,-30)
   draw_polyline(PackedVector2Array([point,end,end+Vector2(20,0)]),Color("#807759"),1.3,true)
   detail_label.position=end+Vector2(20,-16)
func magnify(factor:float)->void:
 magnification=clampf(magnification*factor,.65,4.)
 queue_redraw()
 inspected.emit()
func _gui_input(event:InputEvent)->void:
 if texture==null:return
 if event is InputEventMouseButton and touches.is_empty():
  if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:magnify(1.15)
  elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:magnify(1./1.15)
  elif event.button_index==MOUSE_BUTTON_LEFT:mouse_drag=event.pressed
 elif event is InputEventMouseMotion and mouse_drag and touches.is_empty():
  pan+=event.relative;queue_redraw()
  if event.relative.length()>2.:inspected.emit()
 elif event is InputEventScreenTouch:
  if event.pressed and not event.canceled:touches[event.index]=event.position;mouse_drag=false
  else:touches.erase(event.index)
 elif event is InputEventScreenDrag and touches.has(event.index):
  var before:Vector2=touches[event.index]
  touches[event.index]=event.position
  if touches.size()==1:pan+=event.position-before;queue_redraw();inspected.emit()
  elif touches.size()==2:
   var other:Vector2=touches.values()[1] if touches.keys()[0]==event.index else touches.values()[0]
   magnify(event.position.distance_to(other)/maxf(1.,before.distance_to(other)))
 accept_event()
