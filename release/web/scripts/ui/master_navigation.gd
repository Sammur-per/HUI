extends Control
## Persistent five-section navigation; source artwork remains the signed entrance atlas.
const BOOK=preload("res://scripts/core/return_life/volumes.gd")
const DEEP_BLUE:=Color("#082737")
const BLUE_INK:=Color("#244858")
const IVORY:=Color("#fff5e3")
var tabs:TabContainer
var entries:Dictionary={}
var shell:Control
var disc:Control
var life_heading:Label
var life_note:Label
const TOUR_TEXT:=["万物 · 选择想体验的生命","创生 · 体验水滴的一生","图鉴 · 回看认识的万物","手记 · 翻阅已收藏的旅程","归处 · 查看足迹与设置"]
var tour_time:=0.
var tour:Control
var fox_guide:Control
var life_action:Button
var selected_life:="fox"
var illustration:Control
var fox_hit:Button
var fox_local:=Vector2(-170.571,159.862)
var completed_lives:Dictionary={}
var volume_count:=0

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper:=TextureRect.new()
	paper.texture=preload("res://assets/ui/entrance_v2/paper.png")
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var margin:=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:margin.add_theme_constant_override("margin_"+side,32)
	for side in ["top","bottom"]:margin.add_theme_constant_override("margin_"+side,24)
	add_child(margin)
	tabs=TabContainer.new()
	tabs.name="LifeNavigation"
	tabs.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	tabs.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	tabs.add_theme_font_size_override("font_size",24)
	for state in ["tab_selected","tab_unselected","tab_hovered","tab_disabled","tab_focus"]:
		var style:=ChapterStyle.paper()
		style.bg_color=DEEP_BLUE if state=="tab_selected" else Color(1,1,1,0)
		if state=="tab_hovered":style.bg_color=Color("#e0e4dc")
		style.border_color=DEEP_BLUE if state=="tab_selected" else Color("#a4afa6")
		style.content_margin_left=28
		style.content_margin_right=28
		style.content_margin_top=20
		style.content_margin_bottom=20
		tabs.add_theme_stylebox_override(state,style)
	tabs.add_theme_color_override("font_selected_color",IVORY)
	for key in ["font_unselected_color","font_hovered_color"]:tabs.add_theme_color_override(key,BLUE_INK)
	margin.add_child(tabs)
	var bar:=tabs.get_tab_bar()
	bar.tab_alignment=TabBar.ALIGNMENT_CENTER
	bar.gui_input.connect(_tab_touch.bind(bar))
	for spec in [["万物","万物之生"],["创生","万物皆可成为"],["图鉴","万物图鉴"],["手记","洄归手记"],["归处","此身·此间"]]:
		var content:=VBoxContainer.new()
		content.name=spec[0]
		content.add_theme_constant_override("separation",12)
		tabs.add_child(content)
		var heading:=ChapterStyle.label(32,DEEP_BLUE)
		heading.text=spec[1]
		content.add_child(heading)
		entries[spec[0]]=content
	tabs.current_tab=0
	tour=Control.new()
	add_child(tour)
	tour.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tour.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tour.draw.connect(_draw_tour)


func mount(owner_shell:Control)->void:
	shell=owner_shell
	var body:=HBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	entries["万物"].add_child(body)
	illustration=Control.new()
	illustration.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	illustration.size_flags_stretch_ratio=2.0
	body.add_child(illustration)
	disc=preload("res://scripts/ui/entrance_disc.gd").new()
	disc.mouse_filter=Control.MOUSE_FILTER_IGNORE
	illustration.add_child(disc)
	disc.medallion.hide()
	fox_hit=Button.new()
	fox_hit.name="FoxLifeOnAstrolabe"
	fox_hit.tooltip_text="赤狐 · 林间初醒"
	fox_hit.custom_minimum_size=Vector2(48,48)
	fox_hit.size=Vector2(48,48)
	for state in ["normal","hover","pressed","disabled","focus"]:fox_hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	fox_hit.pressed.connect(select_life.bind("fox"))
	illustration.add_child(fox_hit)
	var fit:=func():
		var ratio:=minf(illustration.size.x/1672.0,illustration.size.y/941.0)
		disc.fit(ratio)
		disc.position=(illustration.size-Vector2(1672,941)*ratio)*0.5
	illustration.resized.connect(fit)
	fit.call_deferred()
	var life:=VBoxContainer.new()
	life.custom_minimum_size.x=285
	life.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	life.alignment=BoxContainer.ALIGNMENT_CENTER
	life.add_theme_constant_override("separation",14)
	body.add_child(life)
	life_heading=ChapterStyle.label(30,BLUE_INK)
	life.add_child(life_heading)
	life_note=ChapterStyle.label(19)
	life_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	life_note.custom_minimum_size.y=100
	life.add_child(life_note)
	var choices:=HBoxContainer.new()
	life.add_child(choices)
	for item in [["fox","赤狐"],["water","水滴"]]:
		var button:=Button.new()
		button.text=item[1]
		button.custom_minimum_size=Vector2(112,48)
		shell._skin(button,false)
		button.pressed.connect(select_life.bind(item[0]))
		choices.add_child(button)
	life_action=Button.new()
	life_action.custom_minimum_size.y=56
	shell._skin(life_action,true)
	for state:String in ["normal","hover","pressed"]:
		var style:=life_action.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.bg_color={"normal":BLUE_INK,"hover":Color("#345b69"),"pressed":DEEP_BLUE}[state]
		style.border_color=DEEP_BLUE
		life_action.add_theme_stylebox_override(state,style)
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		life_action.add_theme_color_override(key,IVORY)
	life_action.pressed.connect(_open_life)
	life.add_child(life_action)
	fox_guide=Control.new()
	fox_guide.name="FoxEntryGuide"
	fox_guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	life_action.add_child(fox_guide)
	fox_guide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	fox_guide.offset_left=-242
	fox_guide.offset_right=-5
	fox_guide.offset_top=-24
	fox_guide.offset_bottom=24
	fox_guide.draw.connect(_draw_fox_guide)
	shell.buttons["forest_world"]=life_action
	var restart:=Button.new()
	restart.text="重历此生 · 保留此前旅程"
	restart.custom_minimum_size.y=48
	shell._skin(restart,false)
	restart.pressed.connect(_confirm_restart)
	life.add_child(restart)
	shell.buttons["restart_life"]=restart
	var journeys:=OptionButton.new()
	journeys.custom_minimum_size.y=48
	journeys.tooltip_text="切换独立的未完旅程，不覆盖存档"
	for slot in BOOK.list_journeys():
		journeys.add_item("最初的旅程" if slot=="user://fox_world_seven" else "独立旅程 "+str(journeys.item_count+1))
		journeys.set_item_metadata(journeys.item_count-1,slot)
		if slot==BOOK.selected_journey():journeys.selected=journeys.item_count-1
	journeys.item_selected.connect(func(index:int):
		if BOOK.select_journey(journeys.get_item_metadata(index)):select_life(selected_life)
		else:shell.toast("旅程索引已保护，未更改原存档"))
	life.add_child(journeys)
	var volumes:Array=[]
	var volume_ids:PackedStringArray=DirAccess.get_directories_at(BOOK.ROOT) if DirAccess.dir_exists_absolute(BOOK.ROOT) else PackedStringArray()
	for id in volume_ids:
		var row:Dictionary=BOOK.read_volume(id)
		if not row.is_empty():
			volumes.append(row)
			completed_lives[row.life]=true
	volume_count=volumes.size()
	var catalogue:=ScrollContainer.new()
	catalogue.size_flags_vertical=Control.SIZE_EXPAND_FILL
	entries["图鉴"].add_child(catalogue)
	var notes:=preload("res://scenes/zhiwei/journey_catalogue.gd").new()
	catalogue.add_child(notes)
	notes.populate(volumes)
	var lived:=ChapterStyle.label(25)
	lived.text="已历 %d 类生命 · 留存 %d 段旅程"%[completed_lives.size(),volume_count]
	entries["归处"].add_child(lived)
	select_life("fox")

func _curve(c:Control,a:Vector2,b:Vector2,bend:Vector2)->void:
	var ink:=Color("#846936")
	var control:=(a+b)*.5+bend
	var segments:=maxi(9,ceili((a.distance_to(control)+control.distance_to(b))/5.))
	for i in range(0,segments,2):
		var t:=float(i)/segments
		var u:=float(i+1)/segments
		c.draw_line(a.lerp(control,t).lerp(control.lerp(b,t),t),a.lerp(control,u).lerp(control.lerp(b,u),u),ink,2.5,true)
	var dir:=control.direction_to(b)
	c.draw_polyline(PackedVector2Array([b-dir*10.+dir.orthogonal()*6.,b,b-dir*10.-dir.orthogonal()*6.]),ink,2.5,true)

func _draw_tour()->void:
	var i:=floori(tour_time/3.)
	if i>=TOUR_TEXT.size():return
	var bar:=tabs.get_tab_bar()
	var r:=bar.get_tab_rect(i)
	var tip:Vector2=tour.get_global_transform().affine_inverse()*(bar.get_global_transform()*(r.get_center()+Vector2(0,r.size.y*.5+3)))
	var x:=clampf(tip.x+20,12,tour.size.x-316)
	var box:=Rect2(x,tip.y+68,300,44)
	tour.draw_style_box(ChapterStyle.paper(),box)
	tour.draw_string(preload("res://assets/ui/fonts/NotoSerifSC.ttf"),box.position+Vector2(0,30),TOUR_TEXT[i],HORIZONTAL_ALIGNMENT_CENTER,300,21,BLUE_INK)
	_curve(tour,box.position+Vector2(55,0),tip,Vector2(-35,5))

func _process(_delta:float)->void:
	if is_visible_in_tree() and is_instance_valid(tour) and tour.visible:
		if tabs.current_tab!=0 or selected_life!="fox":tour_time=15.
		else:tour_time+=_delta
		tour.visible=tour_time<15.
		tour.queue_redraw()
		fox_guide.visible=not tour.visible and selected_life=="fox" and not life_action.disabled

	if is_instance_valid(fox_hit) and fox_hit.is_visible_in_tree():
		var at:Vector2=disc.rings[1].get_global_transform_with_canvas()*fox_local
		fox_hit.position=illustration.get_global_transform_with_canvas().affine_inverse()*at-fox_hit.size*.5

func _tab_touch(event:InputEvent,bar:TabBar)->void:
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		var index:=bar.get_tab_idx_at_point(event.position)
		if index>=0:
			tabs.current_tab=index
			bar.accept_event()

func select_tab(title:String)->void:
	for i in tabs.get_tab_count():
		if tabs.get_tab_title(i)==title:tabs.current_tab=i;return

func select_life(id:String)->void:
	selected_life=id
	shell.buttons.restart_life.visible=id=="fox"
	if id=="fox":
		var archive:=preload("res://scripts/core/fox_world/seven/world_store.gd").new()
		archive.directory=BOOK.current_slot()
		var protected_slot:=archive.directory.is_empty()
		var unfinished:=not protected_slot and not archive.generations().is_empty()
		life_heading.text="林间初醒"
		life_note.text="赤狐 · 动物之生\n"+("存档保护中" if protected_slot else "未完之生" if unfinished else "已历之生" if completed_lives.has("赤狐") else "未历之生")
		life_action.text="存档已保护" if protected_slot else "继续此生" if unfinished else "重历此生" if completed_lives.has("赤狐") else "开启此生"
		life_action.disabled=protected_slot
	else:
		life_heading.text="无定之形"
		life_note.text="水滴 · 自然现象之生\n"+("已历之生" if completed_lives.has("水滴") else "未历之生")
		life_action.text="重历此生" if completed_lives.has("水滴") else "开启此生"
		life_action.disabled=false

	fox_guide.visible=id=="fox" and not life_action.disabled and not tour.visible

func _draw_fox_guide()->void:
	var ink:=Color("#705b36")
	var paper:=ChapterStyle.paper()
	paper.bg_color=Color("#f5ecd7")
	fox_guide.draw_style_box(paper,Rect2(0,2,164,44))
	fox_guide.draw_string(preload("res://assets/ui/fonts/NotoSerifSC.ttf"),Vector2(0,31),"进入狐狸世界",HORIZONTAL_ALIGNMENT_CENTER,164,23,Color("#344d45"))
	var tip:=Vector2(fox_guide.size.x-2,24)
	_curve(fox_guide,Vector2(166,24),tip,Vector2(2,-22))

func _open_life()->void:
	if selected_life=="fox":shell._open_seven_forest()
	else:shell._product_route("res://scenes/genesis/world.tscn")

func _confirm_restart()->void:
	var confirm:=ConfirmationDialog.new()
	confirm.title="重历此生"
	confirm.dialog_text="创建新的独立旅程；此前未完旅程和已收藏卷册都会保留。"
	add_child(confirm)
	confirm.confirmed.connect(func():
		if BOOK.start_new_journey():shell._open_seven_forest()
		else:shell.toast("新旅程未能建立，原存档保持不变")
		confirm.queue_free())
	confirm.canceled.connect(confirm.queue_free)
	confirm.popup_centered()
