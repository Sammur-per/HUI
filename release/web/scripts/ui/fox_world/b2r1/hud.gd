class_name B2ForestHUD
extends Control
var world:Node
var gesture:B2PerceptionGesture
var joystick:=B2Joystick.new()
var sense_button:=B2PerceptionButton.new()
var buttons:Dictionary={}
var status:=Label.new()
var notice:=Label.new()
var _elapsed:=0.0
var map_button:=TouchAction.new()
var exploration_map:Control
var paper:=ColorRect.new()
var knowledge_panel:=PanelContainer.new()
var knowledge_body:=Label.new()
var knowledge_done:=TouchAction.new()
var knowledge_close:=TouchAction.new()
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.color=Color(Color("f2ead6"),.94);paper.mouse_filter=Control.MOUSE_FILTER_IGNORE;paper.position=Vector2(10,8);add_child(paper)
	add_child(joystick);joystick.configure({"radius":66.0,"knob_radius":24.0,"deadzone":.15,"margin":28.0})
	sense_button.gesture=gesture;add_child(sense_button)
	for item:Array in [["observe","观察 E"],["sniff","嗅闻 F"],["listen","倾听 L"],["touch_water","触水 T"],["knowledge","知微 K"],["save","保存 F5"],["pause","暂停 Esc"]]:
		var b:=TouchAction.new();b.caption=str(item[1]).split(" ")[0] if OS.has_feature("android") else item[1];b.size=Vector2(104,48);b.action_icon=load("res://assets/ui/knowledge_hud/%s.svg"%item[0]);b.pressed_start.connect(_capture_target.bind(item[0]));b.activated.connect(_run_action.bind(item[0]));add_child(b);buttons[item[0]]=b
	map_button.action_icon=preload("res://assets/ui/knowledge_hud/map.svg");map_button.caption="地图 M";map_button.size=Vector2(104,48);add_child(map_button)
	map_button.activated.connect(open_map)
	add_child(status);status.position=Vector2(22,14);status.add_theme_font_size_override("font_size",19);status.add_theme_color_override("font_color",Color("344c46"))
	add_child(notice);notice.position=Vector2(22,44);notice.add_theme_font_size_override("font_size",15);notice.add_theme_color_override("font_color",Color("62725b"))
	knowledge_panel.visible=false;knowledge_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=ChapterStyle.paper();knowledge_panel.add_theme_stylebox_override("panel",style);add_child(knowledge_panel)
	var content:=Control.new();content.custom_minimum_size=Vector2(600,320);knowledge_panel.add_child(content)
	knowledge_body.position=Vector2(24,20);knowledge_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;knowledge_body.add_theme_color_override("font_color",Color("344c46"));knowledge_body.add_theme_font_size_override("font_size",20);content.add_child(knowledge_body)
	knowledge_done.caption="完成本地探索";knowledge_done.activated.connect(func()->void:world.call("finish_knowledge"));content.add_child(knowledge_done)
	knowledge_close.caption="返回森林";knowledge_close.activated.connect(func()->void:world.call("close_knowledge"));content.add_child(knowledge_close)
	get_viewport().size_changed.connect(layout_controls);layout_controls()
var pressed_targets:Dictionary={}
func _capture_target(action:String)->void:
	pressed_targets[action]=world.focused_id
func _run_action(action:String)->void:
	var previous:String=pressed_targets.get(action,"")
	pressed_targets.erase(action)
	if action in ["observe","sniff","knowledge"]:
		_refresh_context()
		if previous!=world.focused_id or not buttons[action].visible:return
	world.perform_action("exit" if world.paused_world and action=="save" else action)
func layout_controls()->void:
	size=get_viewport_rect().size
	paper.size=Vector2(minf(800,size.x-20),68)
	map_button.position=Vector2(size.x-244,18)
	sense_button.size=Vector2.ONE*joystick.radius*2.
	sense_button.position=Vector2(size.x-joystick.center.x,joystick.center.y)-sense_button.size*.5
	knowledge_panel.position=(size-Vector2(650,350))*.5;knowledge_panel.size=Vector2(650,350)
	knowledge_body.size=Vector2(560,220)
	knowledge_done.position=Vector2(24,258);knowledge_done.size=Vector2(240,48)
	knowledge_close.position=Vector2(330,258);knowledge_close.size=Vector2(220,48)
	var i:=0
	for key:String in buttons:
		buttons[key].position=Vector2(size.x-218+(i%2)*108,size.y-218+int(i/2)*53);i+=1
func blocks_point(point:Vector2)->bool:
	if is_instance_valid(exploration_map):return true
	if map_button.is_visible_in_tree() and map_button.get_global_rect().has_point(point):return true
	if knowledge_panel.visible and knowledge_panel.get_global_rect().has_point(point):return true
	if joystick.is_visible_in_tree() and point.distance_to(joystick.center)<=joystick.radius:return true
	if sense_button.is_visible_in_tree() and sense_button.contains(point):return true
	for b:TouchAction in buttons.values():
		if b.is_visible_in_tree() and b.get_global_rect().has_point(point):return true
	return false
func clear_presses()->void:
	joystick._reset()
	for b:TouchAction in buttons.values():b.clear_touch()
	knowledge_done.clear_touch();knowledge_close.clear_touch()
func _process(delta:float)->void:
	_elapsed+=delta
	if _elapsed<.1:return
	_elapsed=0
	_refresh_context()
	if not world.get("play_ready"):status.text="洄 HUI · 正在读取独立探索记录";return
	status.text=world.region_caption() if world.has_method("region_caption") else "洄 HUI · 溪畔林缘"
	if world.get("debug_hud"):
		var stats:Dictionary=world.call("exploration_stats")
		status.text+="    行迹 %d · 感知 %d · 接触 %d · 知识 %d"%[stats.paths,stats.perception,stats.contacts,stats.knowledge]
	notice.text=world.get("message")
	var focused:String=world.get("focused_id")
	var resting:bool=world.get("actual_speed")<=1. and world.get("stationary_seconds")>=.65
	if resting and not focused.is_empty() and not world.get("paused_world") and not world.get("knowledge_open"):
		var nearby:String=world.call("target_name",focused)
		if not notice.text.contains(nearby):notice.text+=" · 身边："+nearby
	buttons.pause.caption="继续" if world.get("paused_world") else "暂停"
	buttons.save.caption="保存退出" if world.get("paused_world") else "保存"
	for key:String in buttons:buttons[key].available=not world.get("paused_world") or key in ["pause","save"]

func show_knowledge(text:String,source:String,evidence:String)->void:
	knowledge_body.text=text+"\n\n来源："+source+"\n核验依据："+evidence
	knowledge_panel.visible=true;clear_presses()
func hide_knowledge()->void:knowledge_panel.visible=false;clear_presses()

# Visibility follows real interaction gates, not proximity-only decoration.
# Action handlers remain the authority for keyboard/mouse/touch execution.
func _refresh_context()->void:
	if not is_instance_valid(world) or not world.get("play_ready"):return
	var paused:bool=world.get("paused_world")
	var studying:bool=world.get("knowledge_open")
	map_button.visible=not paused and not studying and world.has_method("capture_region_study")
	joystick.visible=not paused and not studying
	sense_button.visible=not paused and not studying
	var eligible:Dictionary={}
	var id:String=world.get("focused_id")
	if not id.is_empty() and world.descriptors.has(id):
		var entity:Dictionary=world.descriptors[id]
		for action:String in ["observe","sniff"]:
			var limit:float=world._tuning.get(action+"_distance_px",0.)
			eligible[action]=action in entity.actions and world.interactions.eligible(id,world.player.position,limit)
			if eligible[action] and world.has_method("ancient_target") and (world.ancient_target(id) or world.plants.has(id)):
				var site:String=world.nearest_site(id) if world.ancient_target(id) else ""
				eligible[action]=world.rejection(id,site,action) ==""
		if world.interactions.eligible(id,world.player.position,115.) and world.exploration.has_contact(id,"observe"):
			for key:String in world.manager.contracts.knowledge_entries:
				if not world.manager.contracts.verified_pair(id,key).is_empty():eligible.knowledge=true;break
			if world.has_method("enter_tree_study") and world.exploration.tree_unit_available():
				var study=load("res://data/zhiwei/tree_water.json")
				if study!=null and study.data.entity_id==id:eligible.knowledge=true
	if not id.is_empty() and world.has_node("regional_knowledge"):
		for key:String in preload("res://data/zhiwei/regional_notes.json").data:
			var row:Dictionary=preload("res://data/zhiwei/regional_notes.json").data[key]
			if not row.get("archived",false) and row.review_status=="human_verified" and row.entity_id==id and world.get_node("regional_knowledge").near_unit(key,id) and world.exploration.has_contact(id,"touch_water" if key=="water.oxygen" else "observe"):eligible.knowledge=true
	if world.has_method("configure_sound_sites"):
		for source_id:String in world.sound_sites:
			if not world.emitters.has(source_id):continue
			var source:Dictionary=world.sound_sites[source_id]
			if world.player.position.distance_to(source.at)<float(source.range) and world._line_clear(world.player.position,source.at,source.entity):eligible.listen=true;break
	if world.has_method("water_action"):
		var hit:Dictionary=preload("res://scripts/ui/fox_world/r2c2/water_contact.gd").resolve(world)
		eligible.touch_water=hit.ok
		eligible.drink=hit.ok and world.actual_speed<=1. and world.stationary_seconds>=float(world._tuning.dwell_seconds)
	for key:String in buttons:
		var show:=not studying and (key=="pause" or (key=="save" and paused) or (not paused and bool(eligible.get(key,false))))
		if buttons[key].visible and not show:buttons[key].clear_touch()
		buttons[key].visible=show and not (paused and world.get("pause_card")!=null)
	var row:=0
	for key:String in buttons:
		if key=="pause":buttons[key].position=Vector2(size.x-126,18)
		elif buttons[key].visible:
			buttons[key].position=Vector2(size.x-126,sense_button.position.y-58-row*54);row+=1


func open_map()->void:
	if is_instance_valid(exploration_map) or not world.has_method("capture_region_study") or world.paused_world or world.knowledge_open:return
	exploration_map=preload("res://scripts/ui/fox_world/v3/exploration_map.gd").new()
	var layer:=CanvasLayer.new()
	layer.layer=75
	world.add_child(layer)
	layer.add_child(exploration_map)
	exploration_map.tree_exited.connect(layer.queue_free)
	exploration_map.open(world)
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_M:
		open_map()
		get_viewport().set_input_as_handled()
