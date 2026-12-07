extends Control
## Tree plate in normalized illustration coordinates. All gestures share one transform.
signal observed(part: String)
signal watched
signal leave
const UNIT = preload("res://data/zhiwei/tree_water.json")
const TREE = preload("res://assets/runtime/m4b/vegetation/ancient_b/color.png")
var zoom := 1.0
var offset := Vector2.ZERO
var fingers := {}
var active := ""
var elapsed := -1.0
var detail := Label.new()
var column := VBoxContainer.new()
var query := LineEdit.new()
var show_deep := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#f6efdc")
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", paper)
	panel.anchor_left = .72
	panel.anchor_right = 1
	panel.anchor_bottom = 1
	add_child(panel)
	var scroll := ScrollContainer.new()
	var margins:=MarginContainer.new()
	for side in ["left","right","top","bottom"]:margins.add_theme_constant_override("margin_"+side,20)
	panel.add_child(margins)
	margins.add_child(scroll)
	scroll.add_child(column)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = UNIT.data.title
	title.add_theme_font_size_override("font_size",24)
	title.add_theme_color_override("font_color",Color("#4b4734"))
	column.add_child(title)
	add_button("归境",func():leave.emit())
	add_button("万物手札",func():journal_requested.emit())
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color",Color("#414a37"))
	column.add_child(detail)
	detail.text = UNIT.data.basic+"  轻触结构，可拖动或缩放。"
	add_button("深入解释",func():show_deep=not show_deep;describe())
	add_button("循水观察",func():elapsed=0.0)
	add_button("问微",func():query.visible=not query.visible;question_box.visible=query.visible)
	query.placeholder_text="输入关于根、树皮、输水或叶片的问题"
	column.add_child(query)
	query.hide()
	query.text_submitted.connect(ask_provider)
	column.add_child(question_box)
	question_box.hide()
	for pair:Array in UNIT.data.questions:
		var b := Button.new()
		b.text=pair[0]
		b.pressed.connect(func():select_part(pair[1],false))
		question_box.add_child(b)
	var related:=Button.new()
	related.text="知乎 · 补充阅读"
	related.pressed.connect(related_reading)
	question_box.add_child(related)
	var references:=VBoxContainer.new()
	add_button("来源 · 展开",func():references.visible=not references.visible)
	column.add_child(references)
	references.hide()
	for source:Dictionary in UNIT.data.sources:
		var link:=LinkButton.new()
		link.text=source.name+" · 已核验"
		link.uri=source.url
		link.add_theme_color_override("font_color",Color("#455843"))
		references.add_child(link)
	resized.connect(queue_redraw)

var question_box := VBoxContainer.new()

func add_button(caption:String, callback:Callable) -> void:
	var b:=Button.new()
	b.text=caption
	b.flat=true
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color",Color("#455843"))
	b.add_theme_color_override("font_hover_color",Color("#825b32"))
	b.pressed.connect(callback)
	column.add_child(b)

func answer(question:String)->void:
	for pair:Array in [["树皮","bark"],["根","roots"],["输水","wood"],["树干","wood"],["叶","leaves"],["蒸腾","leaves"]]:
		if question.contains(pair[0]):
			select_part(pair[1],false)
			return
	detail.text="离线手札尚未收录这个问题。可以继续观察或归境。"

func select_part(id:String, count_observation:bool)->void:
	active=id
	describe()
	if count_observation:observed.emit(id)
	queue_redraw()

func describe()->void:
	for part:Dictionary in UNIT.data.structures:
		if part.id==active:
			detail.text=part.name+"\n"+part.basic+("\n\n"+part.deep if show_deep else "")
			return
	detail.text=UNIT.data.deep if show_deep else UNIT.data.basic

func plate()->Rect2:
	var extent:=TREE.get_size()*minf(size.x*.66/TREE.get_width(),size.y*.88/TREE.get_height())*zoom
	return Rect2(Vector2(size.x*.36,size.y*.51)+offset-extent*.5,extent)

func anchor(part:Dictionary)->Vector2:
	var r:=plate()
	return r.position+r.size*Vector2(part.at[0],part.at[1])

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#f4ecd6"))
	draw_texture_rect(TREE,plate(),false)
	for part:Dictionary in UNIT.data.structures:
		var p:=anchor(part)
		var end:=p+Vector2(48,-16)
		draw_circle(p,4,Color("#866d3b"))
		draw_line(p,end,Color("#786647"),1.4,true)
		draw_string(ThemeDB.fallback_font,end,part.name,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#404635"))
	if active=="wood":
		var center:=Vector2(size.x*.13,size.y*.72)
		for ring:Array in [[46,"6d5441"],[41,"cfac73"],[31,"927152"]]:
			draw_circle(center,ring[0],Color(ring[1]),true,-1,true)
		draw_string(ThemeDB.fallback_font,center+Vector2(-47,66),"树干横切示意",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#534834"))
	if elapsed>=0:
		var points:=PackedVector2Array()
		for index in [0,2,3]:points.append(anchor(UNIT.data.structures[index]))
		points.append(points[2]+Vector2(16,-32))
		var at:=minf(elapsed/float(UNIT.data.phenomenon.duration)*3,2.999)
		var i:=floori(at)
		draw_line(points[i],points[i].lerp(points[i+1],at-i),Color("#52776d"),2,true)
		draw_circle(points[i].lerp(points[i+1],at-i),3,Color("#52776d"))

func _process(delta:float)->void:
	if elapsed<0:return
	elapsed+=delta
	if elapsed>=float(UNIT.data.phenomenon.duration):
		elapsed=-1
		watched.emit()
	queue_redraw()

func focus_at(p:Vector2)->void:
	for part:Dictionary in UNIT.data.structures:
		if anchor(part).distance_to(p)<36:
			select_part(part.id,true)
			return

func magnify(factor:float,p:Vector2)->void:
	var old:=zoom
	zoom=clampf(zoom*factor,.7,3)
	var center:=Vector2(size.x*.36,size.y*.51)
	offset=(p-center)-(p-center-offset)*(zoom/old)
	queue_redraw()

var press:=Vector2.ZERO
var moved:=false
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:magnify(1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.15,e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:press=e.position;moved=false
			elif not moved:focus_at(e.position)
	elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		moved=moved or press.distance_to(e.position)>5
		offset+=e.relative
		queue_redraw()
	elif e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index]=e.position
			if fingers.size()==1:press=e.position;moved=false
			else:moved=true
		else:
			fingers.erase(e.index)
			if not moved and not e.canceled:focus_at(e.position)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var old:Vector2=fingers[e.index]
		fingers[e.index]=e.position
		moved=true
		if fingers.size()==1:offset+=e.position-old
		elif fingers.size()==2:
			var other:Vector2=fingers.values()[1] if fingers.keys()[0]==e.index else fingers.values()[0]
			magnify(e.position.distance_to(other)/maxf(1,old.distance_to(other)),(e.position+other)*.5)
		queue_redraw()
signal journal_requested

func show_journal(rows:Array)->void:
	var lines:=PackedStringArray(["万物手札 · 古树"])
	for row:Dictionary in rows:
		var key:String=row.detail.get_slice("/",1)
		var caption:="循水观察"
		for part:Dictionary in UNIT.data.structures:
			if part.id==key:caption=part.name
		lines.append("%s　森林时间 %.1f 秒"%[caption,row.seconds])
	if rows.is_empty():lines.append("尚未留下结构观察。")
	detail.text="\n".join(lines)

var pending_question:HTTPRequest

func ask_provider(question:String)->void:
	var text:=question.strip_edges()
	if text.is_empty() or text.length()>300:
		detail.text="请输入 1 至 300 字的古树问题。"
		return
	answer(text)
	if is_instance_valid(pending_question):
		pending_question.cancel_request()
		pending_question.queue_free()
	var request:=HTTPRequest.new()
	pending_question=request
	add_child(request)
	request.timeout=8
	request.request_completed.connect(func(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray):
		request.queue_free()
		if request!=pending_question:return
		pending_question=null
		if result!=HTTPRequest.RESULT_SUCCESS or code!=200:return
		var reply:Variant=JSON.parse_string(body.get_string_from_utf8())
		if not reply is Dictionary or reply.get("ok")!=true or not reply.get("answer") is String:return
		var evidence:Variant=reply.get("source_indices",[])
		if not evidence is Array or evidence.is_empty():return
		var sources:=PackedStringArray()
		for index in evidence:
			if not (index is int or index is float) or int(index)!=index or index<0 or index>=UNIT.data.sources.size():return
			sources.append(UNIT.data.sources[int(index)].name)
		detail.text="AI 问微 · "+reply.answer.left(650)+"\n"+"、".join(sources)
		if show_deep:detail.text+="\n"+str(reply.get("deep","")).left(800)
		if not str(reply.get("uncertainty","")).is_empty():detail.text+="\n"+str(reply.uncertainty).left(180)
	)
	var payload:={"knowledge_id":UNIT.data.knowledge_id,"structure":active,"question":text,"life_id":"fox"}
	var err:=request.request("http://127.0.0.1:8788/v1/inquiry",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(payload))
	if err!=OK:
		request.queue_free()
		pending_question=null
func related_reading()->void:
	if question_box.has_node("related_request"):return
	var request:=HTTPRequest.new()
	request.name="related_request"
	request.timeout=8
	question_box.add_child(request)
	request.request_completed.connect(func(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray):
		request.queue_free()
		if result!=HTTPRequest.RESULT_SUCCESS or code!=200:return
		var reply:Variant=JSON.parse_string(body.get_string_from_utf8())
		if not reply is Dictionary or reply.get("ok")!=true or not reply.get("sources") is Array:return
		for source in reply.sources.slice(0,3):
			if not source is Dictionary:continue
			var url:=str(source.get("url",""))
			if not url.begins_with("https://www.zhihu.com/") and not url.begins_with("https://zhuanlan.zhihu.com/"):continue
			var link:=LinkButton.new()
			link.text="知乎 · "+str(source.get("title","")).left(28)
			link.uri=url
			link.tooltip_text="补充阅读 · 科学内容未核验"
			link.set_meta("related_link",true)
			question_box.add_child(link)
	)
	for child in question_box.get_children():
		if child.has_meta("related_link"):child.queue_free()
	detail.text="知乎补充阅读需已授权的本地服务。手札内容仍可浏览。"
	var q:String=query.text.strip_edges().left(300)
	if q.is_empty():q="古树的木质部如何输水"
	var err:=request.request("http://127.0.0.1:8788/v1/related",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"knowledge_id":UNIT.data.knowledge_id,"question":q}))
	if err!=OK:request.queue_free()
