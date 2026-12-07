extends Node2D
const NOTES=preload("res://data/zhiwei/regional_notes.json")
var forest:Node
var prompts:Dictionary={}
var selected:=""

var stage:=0
var unit_layer:CanvasLayer
var unit_previous_pause:=false
var specimen_view:Control

func mount(owner_world:Node)->void:
	forest=owner_world
	name="regional_knowledge"
	forest.add_child(self)
	z_index=12
	for key:String in NOTES.data:
		var row:Dictionary=NOTES.data[key]
		if row.get("archived",false) or row.review_status!="human_verified" or not forest.descriptors.has(row.entity_id):continue
		var b:=Button.new()
		b.flat=true
		b.position=Vector2(forest.descriptors[row.entity_id].position)+Vector2(10,-40)
		b.add_theme_color_override("font_color",Color("#806432"))
		b.pressed.connect(select.bind(key))
		add_child(b)
		prompts[key]=b

func near_unit(key:String,id:String)->bool:
	if key=="water.oxygen":
		return not forest.on_deck and preload("res://scripts/ui/fox_world/r2c2/water_contact.gd").resolve(forest).ok
	return forest.interactions.eligible(id,forest.player.position,110)
func _process(_delta:float)->void:
	if is_instance_valid(unit_layer):return
	for key:String in prompts:
		var row:Dictionary=NOTES.data[key]
		var b:Button=prompts[key]
		b.position=Vector2(forest.descriptors[row.entity_id].position)+Vector2(10,-40)
		var near:bool=near_unit(key,row.entity_id)
		if near and key=="water.oxygen":b.position=forest.player.position+Vector2(18,-48)
		b.visible=forest.awakened and not forest.paused_world and not forest.knowledge_open and forest.player.position.distance_to(b.position)<420
		b.disabled=not near
		if (not near or not b.visible) and selected==key:selected="";stage=0
		var distance:float=forest.player.position.distance_to(b.position)
		var strength:=1.-smoothstep(75.,420.,distance)
		var completed:bool=forest.exploration.has_knowledge(row.entity_id)
		b.modulate.a=(.42+.54*strength) if completed else (.45+.45*strength+.08*sin(Time.get_ticks_msec()*.002))
		b.text="✧"
		if near and forest.actual_speed<1.:b.text="✧ "+row.title
		if selected==key:
			if stage==1:b.text=row.title+" · "+row.action
			if stage==2:b.text=row.basic+"\n"+row.scope+"\n"+row.institution+" · 来源／收起"

func open_for_target(entity_id:String)->bool:
	for key:String in NOTES.data:
		if NOTES.data[key].entity_id==entity_id:return select(key)
	return false

func select(key:String)->bool:
	if is_instance_valid(unit_layer):return false
	var row:Dictionary=NOTES.data.get(key,{})
	if row.get("archived",false) or row.get("review_status","")!="human_verified":return false
	if forest.paused_world or forest.knowledge_open or not near_unit(key,row.entity_id):return false
	if not forest.exploration.has_contact(row.entity_id,"touch_water" if key=="water.oxygen" else "observe"):
		forest.message="先靠近岸边，轻触水面。" if key=="water.oxygen" else "先停下，观察身边的"+row.title
		return false
	selected=key
	unit_previous_pause=forest.paused_world
	forest.set_paused(true)
	forest.knowledge_open=true
	forest.overlay.hide()
	unit_layer=CanvasLayer.new()
	unit_layer.layer=74
	forest.add_child(unit_layer)
	var page:=Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	unit_layer.add_child(page)
	# The forest remains the context. Only the right hand journal gets a paper backing.
	var veil:=ColorRect.new()
	veil.color=Color(0.96,0.94,0.88,.2)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(veil)
	var heading:=ChapterStyle.label(29)
	heading.text=row.title
	heading.position=Vector2(28,18)
	heading.size=Vector2(get_viewport_rect().size.x*.64,48)
	page.add_child(heading)
	specimen_view=preload("res://scenes/zhiwei/specimen_view.gd").new()
	specimen_view.name="specimen_view"
	specimen_view.anchor_right=.68
	specimen_view.anchor_bottom=1.
	specimen_view.offset_top=76
	specimen_view.offset_bottom=-88
	if forest.sprites.has(row.entity_id):specimen_view.texture=forest.sprites[row.entity_id].texture
	elif key=="water.oxygen":
		var image:=get_viewport().get_texture().get_image()
		if image!=null and not image.is_empty():
			var extent:=Vector2(image.get_size())
			var crop:=image.get_region(Rect2i(extent*Vector2(.2,.15),extent*Vector2(.6,.55)))
			specimen_view.texture=ImageTexture.create_from_image(crop)
	var study:Dictionary=row.get("study",{})
	if not str(study.get("texture","")).is_empty():specimen_view.texture=load(study.texture)
	page.add_child(specimen_view)
	var view_caption:=ChapterStyle.label(16)
	view_caption.text="查看当前对象 · 可拖动与缩放\n仅呈现现有视图，不推断未显示的结构"
	view_caption.position=Vector2(24,get_viewport_rect().size.y-82)
	view_caption.size=Vector2(get_viewport_rect().size.x*.64,58)
	page.add_child(view_caption)
	var paper:=TextureRect.new()
	paper.texture=preload("res://assets/ui/entrance_v2/paper.png")
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.anchor_left=.68;paper.anchor_right=1.;paper.anchor_bottom=1.
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(paper)
	var margin:=MarginContainer.new()
	margin.anchor_left=.68;margin.anchor_right=1.;margin.anchor_bottom=1.
	for edge in ["left","right"]:margin.add_theme_constant_override("margin_"+edge,24)
	for edge in ["top","bottom"]:margin.add_theme_constant_override("margin_"+edge,24)
	page.add_child(margin)
	var scroll:=ScrollContainer.new()
	margin.add_child(scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",14)
	scroll.add_child(body)
	var note_title:=ChapterStyle.label(24)
	note_title.text="观察手札"
	body.add_child(note_title)
	var leave:=Button.new()
	leave.text="返回森林";leave.custom_minimum_size.y=52
	_skin_note_button(leave);leave.pressed.connect(close_unit);body.add_child(leave)
	var description:=ChapterStyle.label(21)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.text=row.basic
	body.add_child(description)
	var scope:=ChapterStyle.label(17)
	scope.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	scope.text=row.scope
	scope.hide()
	body.add_child(scope)
	var inspect:=Button.new()
	inspect.text="放大查看当前对象";inspect.custom_minimum_size.y=52
	inspect.disabled=specimen_view.texture==null
	_skin_note_button(inspect);body.add_child(inspect)
	var finish:=Button.new()
	finish.text="留下这条观察";finish.custom_minimum_size.y=52
	_skin_note_button(finish);finish.disabled=not structure_seen(key,row.entity_id);body.add_child(finish)
	specimen_view.inspected.connect(func():
		if specimen_view.texture==null or not study.is_empty():return
		record_structure(key,row.entity_id)
		finish.disabled=false
	)
	var inquiry:Dictionary={"knowledge_id":key,"entity_id":row.entity_id,"structure_id":"","label":row.title}
	if not study.is_empty():
		view_caption.text="结构示意 · 可拖动、缩放，轻触标注细看"
		var points:Array=study.points
		var next_index:=0
		while next_index<points.size() and witness_seen(row.entity_id,key+".v1/point/"+str(points[next_index].id)):
			next_index+=1
		var cursor:Dictionary={"index":mini(next_index,points.size()-1)}
		var first:Dictionary=points[cursor.index]
		inquiry.structure_id=first.id
		inquiry.label=first.name
		specimen_view.annotate(first.name,Vector2(first.uv[0],first.uv[1]))
		specimen_view.detail_requested.connect(func():
			var point:Dictionary=points[cursor.index]
			inquiry.structure_id=point.id
			inquiry.label=point.name
			var detail:=key+".v1/point/"+str(point.id)
			if not witness_seen(row.entity_id,detail):
				forest.exploration.note_witnessed_once(row.entity_id,detail)
				if not witness_seen(row.entity_id,detail):return
				forest.save_now()
			description.text=str(point.name)+" · "+str(row.basic)
			if cursor.index==points.size()-1:
				record_structure(key,row.entity_id)
				finish.disabled=not structure_seen(key,row.entity_id)
			cursor.index=(int(cursor.index)+1)%points.size()
			var next:Dictionary=points[cursor.index]
			specimen_view.detail_uv=Vector2(next.uv[0],next.uv[1])
			specimen_view.detail_label.text=next.name
			specimen_view.queue_redraw()
		)
	inspect.pressed.connect(func():specimen_view.magnify(1.3))
	finish.pressed.connect(func():
		if not structure_seen(key,row.entity_id):return
		if not forest.exploration.has_knowledge(row.entity_id):
			if not forest.exploration.record_note(key):
				finish.text="本次观察未能留存"
				return
			forest._update_visuals()
		if not forest.save_now():
			finish.text="保存失败 · 重试"
			return
		finish.text="观察已留存";finish.disabled=true
	)
	var deeper:=Button.new()
	deeper.text="展开 · 观察依据与适用边界";deeper.custom_minimum_size.y=48
	deeper.pressed.connect(func():scope.visible=not scope.visible)
	_skin_note_button(deeper);body.add_child(deeper)
	var ask:=Button.new()
	ask.text="问微 · 离线"
	_skin_note_button(ask);body.add_child(ask)
	var answer:=ChapterStyle.label(17)
	answer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(answer);answer.hide()
	var question:=Button.new()
	question.text=row.get("question","当前观察能说明什么？")
	_skin_note_button(question);body.add_child(question);question.hide()
	ask.pressed.connect(func():
		question.visible=not question.visible
		if not question.visible:answer.hide()
	)
	question.pressed.connect(func():
		answer.set_meta("inquiry_context",inquiry.duplicate())
		answer.text=str(inquiry.label)+" · "+row.basic+"\n"+row.scope+"\n"+row.institution
		answer.show()
	)
	var source_toggle:=Button.new()
	source_toggle.text="来源与核验范围";source_toggle.custom_minimum_size.y=48
	_skin_note_button(source_toggle);body.add_child(source_toggle)
	var source:=ChapterStyle.label(16)
	source.name="verified_source"
	source.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	source.text="已核验限定短注 · "+row.institution+"\n"+row.source_title+"\n"+row.url
	source.hide();body.add_child(source)
	source_toggle.pressed.connect(func():source.visible=not source.visible)
	return true

func structure_seen(key:String,entity_id:String)->bool:
	return witness_seen(entity_id,key+".v1/structure")

func witness_seen(entity_id:String,detail:String)->bool:
	if entity_id.begins_with("habitat."):return forest.exploration.fresh.has(entity_id+"|witness|"+detail)
	for row:Dictionary in forest.exploration.snapshot().experience_records:
		if row.entity_instance_id==entity_id and row.description==detail:return true
	return false

func record_structure(key:String,entity_id:String)->void:
	if structure_seen(key,entity_id):return
	if entity_id.begins_with("habitat."):
		forest.exploration.note(entity_id,"witness",key+".v1/structure")
	else:forest.exploration.note_witnessed_once(entity_id,key+".v1/structure")
	forest.save_now()

func close_unit()->void:
	if not is_instance_valid(unit_layer):return
	unit_layer.queue_free()
	unit_layer=null
	forest.knowledge_open=false
	forest.overlay.show()
	forest.set_paused(unit_previous_pause)
	selected=""
	stage=0

func _skin_note_button(button:Button)->void:
	for mode:String in ["normal","hover","pressed","focus","disabled"]:
		var style:=ChapterStyle.paper()
		if mode=="pressed":style.bg_color=Color("#e5d6b7")
		if mode=="disabled":style.bg_color=Color("#eee6d4")
		button.add_theme_stylebox_override(mode,style)
	button.add_theme_color_override("font_color",Color("#314c4a"))
	button.add_theme_color_override("font_disabled_color",Color("#929983"))
	button.add_theme_font_size_override("font_size",20)

func _input(event:InputEvent)->void:
	if is_instance_valid(unit_layer) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
		close_unit()
		get_viewport().set_input_as_handled()
