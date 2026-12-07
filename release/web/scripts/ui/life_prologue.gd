extends Control
## One continuous, offline 47-second illustrated timeline; never changes scenes.
signal completed(skipped: bool)
const DURATIONS := [7.0,7.0,7.0,7.0,7.0,7.0,5.0]
const TOTAL := 47.0
const PAPER := Color("#F1E6CE")
const INK := Color("#9C896D")
const TEXT := Color("#64533F")
const GOLD := Color("#C1A16B")
const COPY := [
	["天地悠悠，","万物循其流。"],
	["而你，恰好于此时、此地，","成为了此生的自己。"],
	["若循着生命的长河逆流而上，","是否还能抵达另一种存在？"],
	["去见飞鸟所见之天，","去历草木所历之岁。"],
	["去往此生未曾抵达之处，","去理解此身之外的万物。"],
	["以万物为途，","以此心为归。"],
	["此间，名为「洄」。",""]]
const NAMES := ["天地初流","此生之我","逆流而上","各有其生","此身之外","此心有归","此间为洄"]
const INK_SHADER = preload("res://assets/ui/prologue/ink-reveal.gdshader")
var elapsed := 0.0
var playing := true
var persist_viewed := true
var state_path := "user://prologue.cfg"
var finished := false
var act := 0
var _host: Control
var _stage: Node2D
var _sprites: Dictionary = {}
var _items: Array[Dictionary] = []
var _labels: Array[Label] = []
var _skip: Button
var _hint: Label
var _centre_word: Label
var _z := 1.0
var _last_tap := -1000
var _focused := true

static func has_viewed(path := "user://prologue.cfg") -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	return bool(config.get_value("prologue","viewed",false))

func setup(host: Control) -> void:
	_host = host

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stage = Node2D.new()
	add_child(_stage)
	for key in ["figure","leaf","bird","tree"]:
		_sprites[key] = _sprite(load("res://assets/ui/prologue/"+key+".png"),330 if key=="figure" else 210)
	_sprites.tree.material.set_shader_parameter("wind",2.0)
	# Atlas regions reuse complete independent cutouts, not seven scene plates.
	_add_item("whale","outer-objects",Rect2(394,114,351,187),Vector2(-300,-245),235,true)
	_add_item("satellite","outer-objects",Rect2(180,232,271,175),Vector2(190,-245),138,true)
	_add_item("moon","outer-objects",Rect2(882,310,183,175),Vector2(90,242),95,false)
	_add_item("portrait","middle-objects",Rect2(340,265,155,183),Vector2(-390,178),136,false)
	_add_item("flower","middle-objects",Rect2(501,832,208,208),Vector2(170,240),125,true)
	_add_item("temple","middle-objects",Rect2(717,270,229,179),Vector2(397,-203),160,false)
	_add_item("camera","middle-objects",Rect2(712,836,180,110),Vector2(-470,15),127,false)
	_add_item("book","inner-objects",Rect2(491,249,266,153),Vector2(-40,-275),130,false)
	_add_item("cup","inner-objects",Rect2(744,346,174,132),Vector2(-150,218),105,false)
	_add_item("city","outer-objects",Rect2(855,660,250,190),Vector2(458,-25),142,false)
	_add_item("shell","inner-objects",Rect2(748,715,178,188),Vector2(-320,-88),76,false)
	for i in 2:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
		label.add_theme_color_override("font_color",TEXT)
		add_child(label)
		_labels.append(label)
	_centre_word = Label.new()
	_centre_word.text="洄"
	_centre_word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_centre_word.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_centre_word.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_centre_word.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	_centre_word.add_theme_color_override("font_color",TEXT)
	add_child(_centre_word)
	_skip=Button.new()
	_skip.text="跳过"
	_skip.flat=true
	_skip.add_theme_color_override("font_color",TEXT)
	_skip.pressed.connect(finish.bind(true))
	_skip.modulate.a=0.64
	add_child(_skip)
	_hint=ChapterStyle.label(14,TEXT)
	_hint.text="轻触，续下一页"
	_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_visuals()

func _sprite(texture: Texture2D, width: float) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture=texture
	node.scale=Vector2.ONE*width/texture.get_width()
	node.set_meta("rest_scale",node.scale.x)
	var material := ShaderMaterial.new()
	material.shader=INK_SHADER
	node.material=material
	_stage.add_child(node)
	return node

func _add_item(id: String, sheet: String, rect: Rect2, at: Vector2, width: float, colour: bool) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas=load("res://assets/ui/prologue/"+sheet+".png")
	atlas.region=rect
	var node := _sprite(atlas,width)
	_items.append({"id":id,"node":node,"home":at,"colour":colour})

func _layout() -> void:
	var view := get_viewport_rect().size
	_z=minf(view.x/1280.0,view.y/720.0)
	_stage.position=view*0.5
	_stage.scale=Vector2.ONE*_z
	_skip.position=Vector2(view.x-110*_z,22*_z)
	_skip.size=Vector2(88,44)*_z
	_hint.position=Vector2(view.x*0.5-150*_z,view.y-36*_z)
	_hint.size=Vector2(300,26)*_z
	_hint.add_theme_font_size_override("font_size",int(14*_z))
	for label in _labels:
		label.size=Vector2(1100,64)*_z
		label.add_theme_font_size_override("font_size",int(30*_z))
	_centre_word.size=Vector2(120,110)*_z
	_centre_word.position=view*0.5-Vector2(60,55)*_z
	if is_instance_valid(_host):
		_centre_word.position=_host.enter.position+_host.enter.size*0.5-Vector2(60,55)*_z
	_centre_word.add_theme_font_size_override("font_size",int(38*_z))
	_update_visuals()

func _ramp(a: float,b: float,t: float) -> float:
	return smoothstep(a,b,t)

func _envelope(a: float,b: float,c: float,d: float,t: float) -> float:
	return _ramp(a,b,t)*(1.0-_ramp(c,d,t))

func act_at(t: float) -> int:
	return mini(int(t/7.0),6)

func seek(t: float) -> void:
	elapsed=clampf(t,0,TOTAL)
	_update_visuals()
	queue_redraw()

func _process(delta: float) -> void:
	if playing and not finished and _focused:
		elapsed=minf(TOTAL,elapsed+delta)
		_update_visuals()
		queue_redraw()
		if elapsed>=TOTAL:
			finish(false)

func river_point(u: float, lane := 0.0) -> Vector2:
	return Vector2(lerpf(-710,710,u),130+sin(u*TAU*1.25+elapsed*0.12)*34+sin(u*TAU*2.4)*9+lane*6)

func leaf_point(t: float) -> Vector2:
	return river_point(lerpf(0.82,0.24,_ramp(14,20.8,t)))-Vector2(0,18)

func _update_visuals() -> void:
	if _labels.is_empty():
		return
	var t:=elapsed
	act=act_at(t)
	var local:=t-float(act)*7.0
	var view:=get_viewport_rect().size
	var text_y: float=[-42.0,180.0,-220.0,-24.0,-35.0,-205.0,-285.0][act]
	for i in 2:
		_labels[i].text=COPY[act][i]
		_labels[i].position=view*0.5+Vector2(-550,text_y+i*50)*_z
		var fade_start:=3.7 if act==6 else 5.9
		var onset:=2.0+i if act==0 else (0.7+i*0.75)
		_labels[i].modulate.a=_envelope(onset,onset+0.9,fade_start,5.0 if act==6 else 7.0,local)
	_hint.modulate.a=0.45*_ramp(1.5,2.5,t)*(1-_ramp(43,45,t))
	_skip.modulate.a=0.60*_ramp(0.4,1.1,t)
	_centre_word.modulate.a=_envelope(42.5,43.3,44.4,45.3,t)
	var figure: Sprite2D=_sprites.figure
	figure.modulate.a=_envelope(7,8.1,12.5,14.6,t)*0.9
	figure.position=Vector2(0,-75+_ramp(12.5,14.6,t)*155)
	figure.material.set_shader_parameter("reveal",lerpf(-0.04,1.1,_ramp(7,10,t)))
	_set_width(figure,172*(1-_ramp(12.7,14.5,t)*0.45))
	var leaf: Sprite2D=_sprites.leaf
	leaf.modulate.a=_envelope(14.0,15,20.5,22.3,t)
	leaf.position=leaf_point(t)
	leaf.rotation=-0.2+sin(t*1.6)*0.08
	_set_width(leaf,92*(1+_ramp(20,21.7,t)*0.25))
	var bird: Sprite2D=_sprites.bird
	var emerge:=_ramp(20.4,23,t)
	var open_space:=_ramp(27,30,t)
	bird.position=leaf_point(20.4).lerp(Vector2(-407-open_space*87,-78-open_space*75),emerge)+Vector2(0,sin(t*0.8)*6)
	bird.rotation=lerpf(-0.45,0.0,emerge)+sin(t*0.75)*0.025
	_set_width(bird,lerpf(88,235,emerge))
	bird.modulate.a=_envelope(20.5,22,34.5,36.6,t)
	var tree: Sprite2D=_sprites.tree
	tree.position=Vector2(412-open_space*5,-4+open_space*159)
	tree.rotation=sin(t*0.6)*0.006
	_set_width(tree,lerpf(115,390-open_space*90,_ramp(21,23.6,t)))
	tree.modulate.a=_envelope(21,22.8,34.5,36.6,t)*0.92
	tree.material.set_shader_parameter("reveal",lerpf(-0.05,1.1,_ramp(21,24.4,t)))
	tree.material.set_shader_parameter("chroma",0.42*_ramp(23,25,t))
	for i in _items.size():
		var item: Dictionary=_items[i]
		var node: Sprite2D=item.node
		var appear:=28.0+float(i)*0.16
		var home: Vector2=item.home
		var orbit_angle:=atan2(home.y*1.5,home.x)
		var orbit:=Vector2(cos(orbit_angle)*430,sin(orbit_angle)*235)
		var gather:=_ramp(34.1,37.2,t)
		var shift:=_ramp(31.5,34.3,t)
		node.position=home.lerp(orbit,shift).lerp(Vector2(0,112),gather)+Vector2(sin(t*0.3+i)*3,cos(t*0.5+i*1.8)*5)*(1-gather)
		node.scale=Vector2.ONE*float(node.get_meta("rest_scale"))*(1-gather*0.78)
		node.rotation=sin(t*0.3+i)*0.025+gather*0.22
		node.modulate.a=_envelope(appear,appear+1.0,34.7,37.4,t)*0.9
		node.material.set_shader_parameter("chroma",(0.52 if item.colour else 0.0)*(1-_ramp(34,36,t)))
	if is_instance_valid(_host):
		_host.art.modulate.a=_ramp(43.5,46.8,t)
		_host.star.prologue_time(t)

func _set_width(sprite: Sprite2D, width: float) -> void:
	sprite.scale=Vector2.ONE*width/sprite.texture.get_width()

func _draw() -> void:
	var view:=get_viewport_rect().size
	var paper_alpha:=1.0-_ramp(43.5,46.8,elapsed)
	draw_rect(Rect2(Vector2.ZERO,view),Color(PAPER,paper_alpha))
	if not is_instance_valid(_stage):
		return
	draw_set_transform(view*0.5,0,Vector2.ONE*_z)
	var t:=elapsed
	# Stable, extremely faint paper fibres, never per-frame random noise.
	for i in 100:
		var x:=sin(float(i)*73.39)*790
		var y:=sin(float(i)*31.71)*360
		draw_line(Vector2(x,y),Vector2(x+4+float(i%7),y+0.5),Color(INK,0.025*paper_alpha),0.5,true)
	var stars_alpha:=_envelope(1,2,13.2,15.0,t)
	for i in 33:
		var p:=Vector2(sin(float(i)*7.19)*565,-272+float(i%7)*20)
		var alpha:=stars_alpha*(0.30+0.18*sin(t*0.65+float(i)))
		draw_circle(p,1.1,Color(INK,alpha))
		if i%5==0:
			draw_line(p-Vector2(3.4,0),p+Vector2(3.4,0),Color(INK,alpha),0.7,true)
			draw_line(p-Vector2(0,3.4),p+Vector2(0,3.4),Color(INK,alpha),0.7,true)
	var river_alpha:=_envelope(1,2,23.7,29,t)
	for lane in 13:
		var points:=PackedVector2Array()
		for i in 121:
			points.append(river_point(float(i)/120.0,float(lane)-6))
		draw_polyline(points,Color(INK,river_alpha*(0.16 if lane%3==0 else 0.07)),0.9,true)
	# Small surface strokes travel right; the same path's leaf travels left.
	for i in 25:
		var u:=fposmod(float(i)*0.041+t*0.028,1.0)
		var p:=river_point(u,float(i%9)-4)
		draw_line(p,p+Vector2(13,0),Color(INK,river_alpha*0.25),0.8,true)
	# The departing star becomes the first point of the engraved figure.
	if t>=6 and t<9.5:
		var p:=Vector2(-190,-232).lerp(Vector2(0,-235),_ramp(6,7.5,t))
		p.y+=sin(_ramp(6,7.5,t)*PI)*38
		draw_circle(p,2.0,Color(GOLD,_envelope(6,6.3,8.4,9.5,t)))
	# Individual/time orbits outlive the star and dissolve into the river.
	var orbit_alpha:=_envelope(7.6,9.0,12.6,15.0,t)
	for i in 3:
		var r:=135.0+float(i)*28
		var points:=PackedVector2Array()
		for j in 121:
			var a:=float(j)*TAU/120+t*0.045*float(1 if i%2==0 else -1)
			points.append(Vector2(cos(a)*r,sin(a)*r*0.63-72))
		draw_polyline(points,Color(INK,orbit_alpha*0.10),0.8,true)
		var a:=t*0.12+float(i)*2.1
		draw_circle(Vector2(cos(a)*r,sin(a)*r*0.63-72),1.4,Color(GOLD,orbit_alpha*0.45))
	# Fine time lines continue downwards as the figure dissolves, not a black cut.
	var dissolve:=_envelope(12.3,13.0,14.3,15.2,t)
	for i in 14:
		var pts:=PackedVector2Array()
		for j in 40:
			var u:=float(j)/39
			pts.append(Vector2(sin(u*4+float(i)*0.35)*18+float(i-7)*5,lerpf(-145,140,u)))
		draw_polyline(pts,Color(INK,dissolve*0.10),0.7,true)
	# A few old-gold leaves carry the first colour into the tree's time rings.
	var seasons:=_envelope(22.5,24.5,34.6,36.0,t)
	for i in 5:
		var p:=Vector2(335+sin(float(i)*2.1+t*0.22)*74,70+float(i)*13+sin(t*0.45+float(i))*8)
		draw_arc(p,4,0.15,PI*1.2,12,Color(GOLD,seasons*0.45),0.9,true)
	for i in 7:
		var amount:=_ramp(22.0+float(i)*0.35,24.1+float(i)*0.35,t)
		var pts:=PackedVector2Array()
		for j in 129:
			var a:=float(j)*TAU/128
			var radius:=22.0+float(i)*6+sin(a*5+float(i))*1.5
			pts.append(Vector2(-398+cos(a)*radius,145+sin(a)*radius*0.7))
		draw_polyline(pts,Color(INK,seasons*amount*0.18),0.8,true)
	# Returning, not expanding: every travelling ring radius shrinks over time.
	var return_alpha:=_envelope(34.8,36.3,43.1,46.7,t)
	var lift:=_ramp(40.0,43.3,t)
	var target_centre:=Vector2(0,2)
	if is_instance_valid(_host):
		target_centre=(_host.enter.position+_host.enter.size*0.5-view*0.5)/_z
	var centre:=Vector2(0,115).lerp(target_centre,lift)
	var circle_y:=lerpf(0.25,1.0,lift)
	var ratio:=1.0
	if is_instance_valid(_host):
		ratio=_host.art.size.y/941.0/_z
	for i in 8:
		var phase:=fposmod((t-35.0)*0.17+float(i)/8.0,1.0)
		var radius:=lerpf(345,5,phase)
		var alpha:=return_alpha*sin(phase*PI)*0.28*(1-lift)
		var points:=PackedVector2Array()
		for j in 145:
			var a:=float(j)*TAU/144
			points.append(centre+Vector2(cos(a)*radius,sin(a)*radius*circle_y))
		draw_polyline(points,Color(INK,alpha),0.95,true)
	# The last three ellipses lift into the real star chart's circle dimensions.
	for i in 3:
		var desired: float=[464.0,305.0,172.0][i]*ratio
		var r:=lerpf(285-float(i)*62,desired,lift)
		var points:=PackedVector2Array()
		for j in 181:
			var a:=float(j)*TAU/180
			points.append(centre+Vector2(cos(a)*r,sin(a)*r*circle_y))
		var alpha:=_envelope(39.7,42.1,44.8,46.7,t)*0.48
		draw_polyline(points,Color(INK,alpha),1.0,true)
		var turn: float=t*(0.10 if i%2==0 else -0.08)
		for j in 4:
			var a:=turn+float(j)*PI*0.5
			var p:=centre+Vector2(cos(a)*r,sin(a)*r*circle_y)
			draw_circle(p,1.5,Color(GOLD,alpha*0.65))
	var point_alpha:=_envelope(35.5,38.0,43.5,44.5,t)
	draw_circle(centre,1.9,Color(GOLD,point_alpha*0.65))
	# Hide the inherited image's lettering until the live Song-type 洄 has faded.
	# This local paper medallion releases the original 入洄 without double text.
	var lettering_cover:=_envelope(43.2,43.5,45.3,46.3,t)
	draw_circle(target_centre,64.0*ratio,Color(PAPER,lettering_cover))

func advance() -> void:
	if finished:
		return
	var now:=Time.get_ticks_msec()
	if now-_last_tap<350:
		return
	_last_tap=now
	if act>=6:
		finish(true)
	else:
		seek(float(act+1)*7.0)

func _gui_input(event: InputEvent) -> void:
	var tap: bool=event is InputEventScreenTouch and event.pressed
	tap=tap or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not OS.has_feature("android"))
	if tap:
		advance()
		accept_event()

func finish(skipped: bool) -> void:
	if finished:
		return
	finished=true
	playing=false
	if persist_viewed:
		var config:=ConfigFile.new()
		if config.load(state_path)==OK and int(config.get_value("prologue","version",1))>1:
			push_warning("Future prologue preference preserved")
		else:
			config.set_value("prologue","version",1)
			config.set_value("prologue","viewed",true)
			var err:=config.save(state_path)
			if err!=OK:
				push_warning("Prologue viewed flag could not be saved: %d"%err)
	if is_instance_valid(_host):
		_host.art.modulate.a=1
		_host.enter.disabled=false
	completed.emit(skipped)
	queue_free()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_focused=false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_focused=true
