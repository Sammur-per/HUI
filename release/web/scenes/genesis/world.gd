extends Node2D
## Controlled water-life runtime. The model supplies finite currents and confluences.
const OFFLINE={"title":"一滴水的支流","zones":["叶尖","细沟","浅溪"],"flow":[0.6,0.95,1.2],"gates":[0.37,0.65,0.48]}
var spec:Dictionary={}
var events:Array=[]
var points:Array=[]
var visits:Array=[]
var journey:=Crypto.new().generate_random_bytes(12).hex_encode()
var zone:=0
var t:=0.
var side:=.5
var elapsed:=0.
var flowing:=false
var current_sound:=AudioStreamPlayer.new()
var drop_sound:=AudioStreamPlayer.new()
var hud:=VBoxContainer.new()
var wish:=LineEdit.new()
var status:Label
var req:=HTTPRequest.new()
var decision:=ConfirmationDialog.new()
func _ready()->void:
	add_child(hud)
	hud.position=Vector2(45,38)
	hud.add_theme_constant_override("separation",10)
	add_child(current_sound)
	current_sound.stream=preload("res://assets/runtime/m4b/audio/nature/creek_flow.ogg")
	current_sound.volume_db=-22
	add_child(drop_sound)
	drop_sound.stream=preload("res://assets/runtime/m4b/audio/nature/water_drop.wav")
	drop_sound.volume_db=-15
	add_child(req)
	req.timeout=50
	req.request_completed.connect(receive)
	add_child(decision)
	decision.dialog_text="将这段水路收进画卷？"
	decision.confirmed.connect(finish)
	entry()
func clear()->void:
	for n in hud.get_children():hud.remove_child(n);n.queue_free()
func label_text(text:String)->Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_color_override("font_color",Color("#3e594e"))
	hud.add_child(l)
	return l
func button(text:String,action:Callable)->Button:
	var b:=Button.new()
	b.text=text
	b.flat=true
	b.add_theme_color_override("font_color",Color("#486752"))
	b.pressed.connect(action)
	hud.add_child(b)
	return b
func entry()->void:
	label_text("创生  /  写下想体验的生命")
	wish.placeholder_text="例如：想成为一滴水，流进溪谷"
	wish.custom_minimum_size.x=390
	hud.add_child(wish)
	if not OS.has_feature("web"):button("让愿望成形",generate)
	else:wish.hide()
	button("体验已收录生命 · 一滴水",func():begin(OFFLINE,"离线收录"))
	button("回到星盘",home)
	status=label_text("网页版可直接体验已收录的水滴生命。在线创生服务尚未接入。" if OS.has_feature("web") else "当前可构建水滴生命。")
func home()->void:
	get_tree().set_meta("return_to_navigation",true)
	get_tree().change_scene_to_file("res://scenes/app.tscn")
func generate()->void:
	if wish.text.strip_edges().is_empty() or req.get_http_client_status()!=HTTPClient.STATUS_DISCONNECTED:return
	status.text="正在联系本地创生服务……"
	if req.request("http://127.0.0.1:8788/v1/genesis",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"wish":wish.text}))!=OK:status.text="服务暂不可用，仍可体验已收录生命。"
func receive(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	if not spec.is_empty():return
	var d=JSON.parse_string(body.get_string_from_utf8())
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not d is Dictionary or not safe_spec(d):
		status.text="愿望未生成，可修改愿望或选择离线体验。"
		return
	begin(d,"AI 创生")
func safe_spec(d:Dictionary)->bool:
	if not d.get("title") is String or d.title.length()>40:return false
	for k in ["zones","flow","gates"]:
		if not d.get(k) is Array or d[k].size()!=3:return false
	for i in 3:
		if not d.zones[i] is String or d.zones[i].length()>18:return false
		for k in ["flow","gates"]:
			if typeof(d[k][i]) not in [TYPE_INT,TYPE_FLOAT]:return false
		if not (d.flow[i]>=.3 and d.flow[i]<=1.5 and d.gates[i]>=.15 and d.gates[i]<=.85):return false
	return true
func begin(d:Dictionary,origin:String)->void:
	req.cancel_request()
	spec=d.duplicate(true)
	clear()
	label_text(origin+"　·　"+str(spec.title))
	button("初觉 · 从叶尖滑落",wake)
	queue_redraw()
func wake()->void:
	clear()
	flowing=true
	current_sound.play()
	drop_sound.play()
	visit()
	status=label_text("轻按左右键引导水滴，靠近细流汇口时汇流。")
	var left:=button("向左偏流",func():side=clampf(side-.08,.05,.95))
	button("向右偏流",func():side=clampf(side+.08,.05,.95))
	button("汇入支流",join_current)
	button("洄归",func():decision.popup_centered())
	left.release_focus()
func visit()->void:
	visits.append(str(spec.zones[zone]))
	events.append({"detail":"流至"+str(spec.zones[zone]),"seconds":elapsed})
func join_current()->void:
	if not flowing:return
	if absf(side-float(spec.gates[zone]))>.13 or t<.68:
		status.text="靠近下游石隙间的汇口，再随水而行。"
		return
	drop_sound.play()
	events.append({"detail":"在"+str(spec.zones[zone])+"汇流","seconds":elapsed})
	if zone==2:
		flowing=false
		status.text="水路汇入浅溪，可以洄归。"
	else:
		zone+=1
		t=0
		visit()
func _process(delta:float)->void:
	if not flowing or decision.visible:return
	if not current_sound.playing:current_sound.play()
	current_sound.volume_db=lerpf(-27.,-16.,t)
	elapsed+=delta
	t=minf(.93,t+delta*.1*float(spec.flow[zone]))
	side=clampf(side+Input.get_axis("ui_left","ui_right")*delta*.4,.05,.95)
	var p:=point(t,side)
	if points.is_empty() or points.back().distance_to(p)>8:points.append(p)
	queue_redraw()
func point(along:float,lateral:float)->Vector2:
	var s:=get_viewport_rect().size
	return Vector2(s.x*(.55+.13*sin(along*4.2+zone)+.28*(lateral-.5)),s.y*(.1+.83*along))
func _draw()->void:
	draw_rect(get_viewport_rect(),Color("#f6edd7"))
	for bank in 13:
		var path:=PackedVector2Array()
		for i in 65:path.append(point(float(i)/64,float(bank)/12))
		draw_polyline(path,Color("#a4bdb2") if bank%3 else Color("#678e83"),1 if bank%3 else 2,true)
	if spec.is_empty():return
	draw_circle(point(.93,spec.gates[zone]),12,Color("#aa8956"),false,2,true)
	draw_circle(point(t,side),7,Color("#456e76"),true,-1,true)
func finish()->void:
	var volumes=load("res://scripts/core/return_life/volumes.gd")
	var img=get_viewport().get_texture().get_image()
	var id:String=volumes.publish("水滴",spec.title,points,events,visits,img,journey)
	if id!="":
		get_tree().set_meta("returned_volume",id)
		get_tree().change_scene_to_file("res://scenes/return_life/gallery.tscn")
	else:status.text="画卷尚未保存，可留在这里再试。"
