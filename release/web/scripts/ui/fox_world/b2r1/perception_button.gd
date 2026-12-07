class_name B2PerceptionButton
extends Control
var gesture:B2PerceptionGesture
var _paper_style:StyleBoxFlat
func _ready()->void:mouse_filter=Control.MOUSE_FILTER_IGNORE
func contains(point:Vector2)->bool:return get_global_rect().get_center().distance_to(point)<=size.x*.5
func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	var used:=false
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:used=gesture.press(event.index,contains(event.position))
		elif event.index==gesture.owner:used=gesture.release(event.index,contains(event.position),event.canceled)
	elif event is InputEventScreenDrag and event.index==gesture.owner and not contains(event.position):gesture.release(event.index,false,true);used=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		used=gesture.press(-1,contains(event.position)) if event.pressed else gesture.release(-1,contains(event.position))
	elif event is InputEventMouseMotion and gesture.owner==-1 and not contains(event.position):gesture.release(-1,false,true);used=true
	elif event is InputEventKey and event.physical_keycode==KEY_Q and not event.echo:
		used=gesture.press(-2) if event.pressed else gesture.release(-2)
	if used:get_viewport().set_input_as_handled()
func _process(_delta:float)->void:queue_redraw()
func _draw()->void:
	var c:=size*.5
	var edge:=Color("#397c78") if gesture.active else Color("#897555")
	draw_circle(c,c.x-1.,Color("#f3ead7e8"),true,-1,true)
	draw_arc(c,c.x-1.,0,TAU,80,edge,3. if gesture.active else 1.5,true)
	draw_texture_rect(preload("res://assets/ui/knowledge_hud/sense.svg"),Rect2(c-Vector2(19,35),Vector2(38,38)),false)
	draw_string(ThemeDB.fallback_font,Vector2(0,c.y+29),"感知",HORIZONTAL_ALIGNMENT_CENTER,size.x,23,Color("#354a42"))