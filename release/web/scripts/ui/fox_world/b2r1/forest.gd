class_name B2PlayableForest
extends RArtSample
@export var save_slot:="creek"
@export var save_folder:="b2r1"
@export var auto_save:=true
var ground:B2ForestGround
var exploration:B2ExplorationSession
var store:B2SaveStore
var interactions:=B2InteractionSystem.new()
var knowledge:B2KnowledgeSystem
var gesture:=B2PerceptionGesture.new()
var overlay:B2ForestHUD
var play_ready:=false
var paused_world:=false
var message:="初觉 · 慢慢走近森林"
var mode:="hearing"
var descriptors:Dictionary={}
var focused_id:=""
var _focus_locked:=false
var knowledge_open:=false
var _knowledge_ticket:=""
var stationary_seconds:=0.0
var actual_speed:=0.0
var moved_since_load:=false
var _last_physics:=Vector2.ZERO
var _scan_elapsed:=0.0
var _save_elapsed:=0.0
var _last_saved_revision:=-1
var _saved_position:=Vector2(-10000,-10000)
var _colors:Dictionary={}
var _visible_colors:Dictionary={}
var _color_pending:Dictionary={}
var _added_inputs:Array[Dictionary]=[]
var _dead_zones:Dictionary={}
var _last_joy:=Vector2.ZERO
var _closing:=false
var debug_hud:=false
var _probe_elapsed:=0.0
var _perf_last:=0
var _perf_samples:=PackedFloat32Array()
var _perf_max:=0.0
var _perf_slow:=0
var _perf_resume_until:=0
var _resume_gaps:Array[float]=[]
var listen_audio:=AudioStreamPlayer.new()
var _autosave_job:B2AsyncSave
var _tuning:Dictionary={}
var metrics:Dictionary={"path_samples":0,"scene_ready_ms":0,"render_updates":0,"save_ms":0,"max_process_usec":0}
func _ready()->void:
	var start:=Time.get_ticks_usec()
	gesture.realtime_mode=true
	ground_marks.free();ground=B2ForestGround.new();ground_marks=ground
	if not ground.load_cache():push_error("B2 cache validation failed");return
	super._ready()
	if not initialized:return
	player.set_physics_process(false)
	var authorization:=FoxWorldContracts.read_json("res://data/fox_world_m5/b2r1/authorization.json")
	var ids:Array=[]
	for use:Dictionary in layout.placements:
		if use.asset_id not in ids:ids.append(use.asset_id)
	ids.sort()
	if ids!=authorization.get("asset_ids") or authorization.get("ai_callable",true) or authorization.get("global_registry_promotion",true):push_error("B2 scoped use grant mismatch");return
	var configuration:=_session_contracts()
	configuration.documents=manager.contracts.documents.duplicate(true)
	var content:=FoxWorldContracts.read_json("res://data/fox_world_m5/b2r1/tuning.json")
	_tuning=content
	gesture.threshold=clampf(float(content.long_press_seconds),.1,1.0)
	for entry:Dictionary in content.get("knowledge_entries",[]):
		if entry.has("knowledge_id"):configuration.knowledge_entries[entry.knowledge_id]=entry.duplicate(true)
	manager.contracts=configuration
	exploration=_new_exploration(configuration);manager.session=exploration
	store=B2SaveStore.new(exploration,save_slot,save_folder);manager.save_system=store
	knowledge=B2KnowledgeSystem.new(exploration)
	add_child(listen_audio);listen_audio.volume_db=-24
	ground.activate_v3()
	sprites["creek.b1_ancient_01"].material.shader=preload("res://scripts/ui/fox_world/b2r1/tree_detail.gdshader")
	_build_descriptors();interactions.configure(exploration,descriptors,_line_clear)
	exploration.path_added.connect(_path_cell)
	exploration.discovery.connect(_discovery)
	if store.load_saved():message="探索记录已恢复 · 发现不会重复结算"
	elif store.read_only:message="存档已保护，本次只读试玩："+str(store.last_result.status)
	elif not store.last_result.get("preserved",[]).is_empty():message="损坏记录已保留，当前为新的探索"
	var state:=exploration.snapshot()
	player.position=Vector2(state.fox_position[0],state.fox_position[1]);player.direction=float(state.fox_direction[0]) if state.fox_direction[0]!=0 else 1.0
	player.color_strength=1.0;player.update_layers()
	ground.restore_cells(state.path_cells)
	camera.reset_smoothing();_last_physics=player.position
	_update_stream_target();_update_visuals(true)
	get_tree().auto_accept_quit=false
	await get_tree().physics_frame
	if not _free_position(player.position):
		store.read_only=true;message="存档位置与碰撞冲突，原文件只读保护"
		var initial:=_placement("fox");player.position=Vector2(initial.position[0],initial.position[1]);camera.reset_smoothing()
	_last_physics=player.position
	play_ready=true;player.set_physics_process(true)
	_perf_resume_until=Time.get_ticks_msec()+1000
	metrics.scene_ready_ms=(Time.get_ticks_usec()-start)/1000.0
	print("B2_PLAY_READY restored=",store.last_result.get("ok",false)," entities=",layout.placements.size()," path_cells=",exploration.stats().paths," save=",store.get_save_path())
func _build_ground()->void:
	super._build_ground()
	for node in get_children():
		if node is ColorRect and node.z_index==-30:ground.bind_base(node)
func _build_hud()->void:
	add_child(hud);overlay=B2ForestHUD.new();overlay.world=self;overlay.gesture=gesture;hud.add_child(overlay)
func _configure_input()->void:
	for item:Array in [["ui_left",KEY_A],["ui_right",KEY_D],["ui_up",KEY_W],["ui_down",KEY_S]]:
		var event:=InputEventKey.new();event.physical_keycode=item[1]
		if not InputMap.action_has_event(item[0],event):InputMap.action_add_event(item[0],event);_added_inputs.append({"action":item[0],"event":event})
	for item:Array in [["ui_left",JOY_AXIS_LEFT_X,-1.0],["ui_right",JOY_AXIS_LEFT_X,1.0],["ui_up",JOY_AXIS_LEFT_Y,-1.0],["ui_down",JOY_AXIS_LEFT_Y,1.0]]:
		var event:=InputEventJoypadMotion.new();event.device=99;event.axis=item[1];event.axis_value=item[2]
		_dead_zones[item[0]]=InputMap.action_get_deadzone(item[0]);InputMap.action_set_deadzone(item[0],.15)
		InputMap.action_add_event(item[0],event);_added_inputs.append({"action":item[0],"event":event})
func _build_descriptors()->void:
	for use:Dictionary in layout.placements:
		if use.layer!="ysort" or not sprites.has(use.entity_instance_id):continue
		var row:=manager.resources.metadata(use.asset_id)
		var plant:bool=row.category=="vegetation" or use.asset_id.contains("ancient")
		var actions:Array=["observe","approach"]
		var senses:Array=[]
		if plant:
			actions.append_array(["sniff","listen"])
			# V3 first perception reveals nearby small life, not an entire monumental crown.
			if not use.asset_id.contains("ancient"):senses=["hearing","scent"]
		descriptors[use.entity_instance_id]={"position":Vector2(use.position[0],use.position[1]),"region_id":"creek","asset_id":use.asset_id,"name":row.name_zh,"actions":actions,"senses":senses,"enabled":true}
	var water:=_placement("stream")
	descriptors[water.entity_instance_id]={"position":Vector2.ZERO,"region_id":"creek","asset_id":water.asset_id,"name":"溪流","actions":["observe","approach","listen","touch_water"],"senses":["hearing"],"enabled":true}
func _update_stream_target()->void:
	var uv:=stream.world_to_uv(player.position)
	var bank:=CreekStreamProjection.bank_profile(uv.x)
	var side:=signf(uv.y-bank.x)
	if side==0:side=-1
	descriptors[_placement("stream").entity_instance_id].position=stream.uv_to_world(Vector2(uv.x,bank.x+side*(bank.y-.004)))
func _line_clear(from:Vector2,to:Vector2,entity_id:String)->bool:
	var excluded:Array[RID]=[player.get_rid()]
	var target:Node=roots.get(entity_id)
	if target is CollisionObject2D:excluded.append(target.get_rid())
	var endpoint:=to
	if entity_id==_placement("stream").entity_instance_id:
		var distance:=from.distance_to(to)
		endpoint=from.lerp(to,maxf(0,1-22.0/maxf(1,distance)))
	var query:=PhysicsRayQueryParameters2D.create(from+Vector2(0,-5),endpoint+Vector2(0,-5));query.exclude=excluded
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()
func _sweep_clear(from:Vector2,to:Vector2)->bool:
	return not player.test_move(Transform2D(player.rotation,from),to-from)
func _free_position(point:Vector2)->bool:
	for node in player.get_children():
		if node is CollisionShape2D:
			var query:=PhysicsShapeQueryParameters2D.new();query.shape=node.shape;query.transform=Transform2D(player.rotation,point)*node.transform;query.exclude=[player.get_rid()]
			return get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()
	return false
func _path_cell(cell:Dictionary)->void:ground.paint_cell(cell);metrics.path_samples+=1
func _discovery(channel:String,entity_id:String)->void:
	message="新的"+{"perception":"感知","contact":"接触","knowledge":"理解"}.get(channel,channel)+" · "+target_name(entity_id)
func target_name(entity_id:String)->String:
	if not descriptors.has(entity_id):return "林间生命"
	var asset:String=descriptors[entity_id].asset_id
	for item:Array in [["ancient","古树"],["white_flowers","白花"],["fern","蕨类"],["rock","岩石"],["moss","苔藓"],["stream","溪流"]]:
		if asset.contains(item[0]):return item[1]
	return str(descriptors[entity_id].name)
func _choose_focus()->void:
	if _focus_locked and not focused_id.is_empty() and interactions.eligible(focused_id,player.position,125):return
	_focus_locked=false
	var previous:=focused_id
	focused_id=""
	var best:=INF
	for entity_id:String in descriptors:
		var e:Dictionary=descriptors[entity_id]
		if not interactions.eligible(entity_id,player.position,125.):continue
		var offset:Vector2=Vector2(e.position)-player.position
		var facing:=offset.normalized().dot(Vector2(float(player.direction),0.))
		var score:=offset.length()-6.*facing
		if e.asset_id.contains("ancient"):score-=32.
		if entity_id==previous:score-=4.
		if score<best:
			best=score
			focused_id=entity_id
func _physics_process(delta:float)->void:
	if not play_ready or paused_world or knowledge_open:return
	var displacement:=player.position-_last_physics
	actual_speed=displacement.length()/maxf(delta,.001)
	stationary_seconds=stationary_seconds+delta if actual_speed<=float(_tuning.stationary_speed_px) else 0.0
	if displacement.length()>.01 and displacement.length()<48:moved_since_load=true
	exploration.sample_path(player.position,actual_speed>.01,_sweep_clear)
	exploration.update_fox("creek",player.position,Vector2(player.direction,0));exploration.tick_time(delta)
	_last_physics=player.position
func _process(delta:float)->void:
	if not play_ready:return
	var start:=Time.get_ticks_usec()
	_finish_autosave(false)
	_probe_elapsed+=delta
	if OS.has_feature("android") and OS.is_debug_build() and _probe_elapsed>=1.0:_probe_elapsed=0;_write_probe()
	if not paused_world:
		if _perf_last>0:
			var ms:float=(start-_perf_last)/1000.0
			if Time.get_ticks_msec()<_perf_resume_until:_resume_gaps.append(ms)
			else:
				_perf_max=maxf(_perf_max,ms)
				if ms>50:_perf_slow+=1
				if _perf_samples.size()<54000:_perf_samples.append(ms)
		_perf_last=start
	_drive_joystick()
	if paused_world or knowledge_open:return
	super._process(delta)
	_animate_colours(delta)
	gesture.advance(delta);_scan_elapsed+=delta;_save_elapsed+=delta
	if _scan_elapsed>=float(_tuning.sense_tick_seconds):
		_update_stream_target();interactions.scan(player.position,gesture.active,mode,_scan_elapsed,moved_since_load)
		_scan_elapsed=0;_choose_focus();_update_visuals()
	if auto_save and _save_elapsed>=float(_tuning.auto_save_seconds):
		_save_elapsed=0
		if exploration.revision!=_last_saved_revision or player.position.distance_to(_saved_position)>4:_start_autosave()
	metrics.max_process_usec=maxi(metrics.max_process_usec,Time.get_ticks_usec()-start)
func _drive_joystick()->void:
	var direction:Vector2=overlay.joystick.direction if not paused_world else Vector2.ZERO
	if direction.is_equal_approx(_last_joy):return
	_last_joy=direction
	for pair:Array in [[JOY_AXIS_LEFT_X,direction.x],[JOY_AXIS_LEFT_Y,direction.y]]:
		var event:=InputEventJoypadMotion.new();event.device=99;event.axis=pair[0];event.axis_value=pair[1];Input.parse_input_event(event)
func _update_visuals(snap:bool=false)->void:
	for entity_id:String in sprites:
		if sprites[entity_id].get_parent() is CharacterBody2D:continue
		var amount:=.065 if exploration.is_perceived(entity_id) else 0.0
		if interactions.active_perception.has(entity_id):
			var proximity:=1.0-clampf(player.position.distance_to(descriptors[entity_id].position)/float(_tuning.sense_radius_px),0,1)
			amount=maxf(amount,.22+.07*proximity)
		if exploration.has_contact(entity_id):amount=maxf(amount,.30)
		var known:=exploration.has_knowledge(entity_id)
		if known:amount=.43 if entity_id=="creek.b1_ancient_01" else .40
		if _colors.get(entity_id,-1.0)!=amount:
			_colors[entity_id]=amount;_color_pending[entity_id]=true
		if snap:
			_visible_colors[entity_id]=amount;sprites[entity_id].material.set_shader_parameter("color_strength",amount);_color_pending.erase(entity_id)
		if entity_id=="creek.b1_ancient_01":sprites[entity_id].material.set_shader_parameter("knowledge_complete",known)
	var water_id:String=_placement("stream").entity_instance_id
	var water_amount:=.065 if exploration.is_perceived(water_id) else 0.0
	if interactions.active_perception.has(water_id):water_amount=.18
	if exploration.has_contact(water_id):water_amount=.30
	if exploration.has_knowledge(water_id):water_amount=1.
	if _colors.get(water_id,-1.0)!=water_amount:_colors[water_id]=water_amount;_color_pending[water_id]=true
	if snap:_visible_colors[water_id]=water_amount;stream.surface.material.set_shader_parameter("color_strength",water_amount);_color_pending.erase(water_id)
	# Actor pigment is independent of environmental discoveries.
func exploration_stats()->Dictionary:return exploration.stats() if exploration!=null else {"paths":0,"perception":0,"contacts":0,"knowledge":0}
func perform_action(action:String)->Dictionary:
	if action=="exit":
		if not store.read_only and not save_now():return {"ok":false,"reason":"save_failed_no_exit"}
		gesture.suspend();overlay.clear_presses();_dump_performance();_closing=true;_finish_exit();return {"ok":true}
	if action=="pause":set_paused(not paused_world);return {"ok":true}
	if not play_ready or paused_world or knowledge_open:return {"ok":false,"reason":"world_paused"}
	if action=="save":return {"ok":save_now()}
	if action=="knowledge":
		if focused_id.is_empty() or not interactions.eligible(focused_id,player.position,115):message="先走近一个具体生命";return {"ok":false,"reason":"no_target"}
		var selected:=""
		for key:String in manager.contracts.knowledge_entries:
			if not manager.contracts.verified_pair(focused_id,key).is_empty():selected=key;break
		if selected.is_empty():message="本地知识尚待人工核验，暂不授予完整显色";return {"ok":false,"reason":"knowledge_not_human_verified"}
		var result:=knowledge.begin(focused_id,selected)
		if not result.ok:message="先静静观察，再进入知微";return result
		_knowledge_ticket=result.ticket;knowledge_open=true;gesture.suspend();overlay.clear_presses();player.set_physics_process(false)
		overlay.show_knowledge(result.text,result.source,result.review_evidence)
		return result
	var id:String=_placement("stream").entity_instance_id if action=="touch_water" else focused_id
	if id.is_empty():message="慢慢走近，再停留观察";return {"ok":false,"reason":"no_target"}
	var result:=interactions.attempt(id,action,player.position,actual_speed,stationary_seconds)
	metrics.last_action={"action":action,"target":id,"speed":actual_speed,"stationary":stationary_seconds,"result":result.duplicate(true)}
	if result.ok:
		if action=="sniff":mode="scent"
		if action=="listen":
			mode="hearing"
			var audio_id:String=_placement("creek_audio" if id==_placement("stream").entity_instance_id else "forest_audio").entity_instance_id
			var audio:=manager.resources.resolve_entity(audio_id,"preview")
			if audio.ok and audio.resource is AudioStream:
				listen_audio.stream=audio.resource;listen_audio.play()
		if action=="touch_water":stream.touch_world(descriptors[id].position)
		message=target_name(id)+" · "+{"observe":"静静观察","sniff":"循息","listen":"聆听","touch_water":"触水","approach":"接近"}.get(action,action)
		_update_visuals()
	else:message={"pause_to_observe":"稍作停留，再观察或互动","unsupported_action":"这个对象不适合此种互动","out_of_range_or_occluded":"需要更近一些，或换一个无遮挡的位置"}.get(result.reason,"暂时无法互动")
	return result
func save_now()->bool:
	_finish_autosave(true)
	if exploration==null or store==null:return false
	exploration.update_fox("creek",player.position,Vector2(player.direction,0))
	var start:=Time.get_ticks_usec();var ok:=store.save();metrics.save_ms=(Time.get_ticks_usec()-start)/1000.0
	if ok:_last_saved_revision=exploration.revision;_saved_position=player.position;message="探索已保存 · 可退出后继续"
	else:message="未保存，原文件保留："+str(store.last_result.status)
	return ok
func _start_autosave()->void:
	if _autosave_job!=null or store.read_only:return
	exploration.update_fox("creek",player.position,Vector2(player.direction,0))
	_autosave_job=B2AsyncSave.new()
	var start:=Time.get_ticks_usec()
	var error:=_autosave_job.start(exploration,save_slot,save_folder)
	metrics.autosave_launch_ms=(Time.get_ticks_usec()-start)/1000.0
	if error!=OK:_autosave_job=null;message="自动保存未启动；可手动保存"
func _finish_autosave(wait:bool)->void:
	if _autosave_job==null or (not wait and _autosave_job.running()):return
	var result:=_autosave_job.finish()
	store.last_result=result.duplicate(true)
	if result.get("read_only",false):store.read_only=true
	if result.get("ok",false):
		_last_saved_revision=_autosave_job.revision;_saved_position=_autosave_job.position
		metrics.autosave_worker_ms=result.worker_ms
	else:message="自动保存未完成，原文件保留；请手动保存"
	_autosave_job=null
func set_paused(value:bool)->void:
	if not play_ready:return
	if knowledge_open:close_knowledge()
	if paused_world==value:
		if value:gesture.suspend();overlay.clear_presses()
		return
	paused_world=value;overlay.clear_presses()
	for action:String in ["ui_left","ui_right","ui_up","ui_down"]:Input.action_release(action)
	if value:
		_perf_last=0;_dump_performance()
		gesture.suspend();knowledge.cancel_all();player.set_physics_process(false);save_now();message="已暂停 · 可继续，或保存退出"
	else:
		_perf_last=0;_perf_resume_until=Time.get_ticks_msec()+1000
		gesture.resume();_last_physics=player.position;player.set_physics_process(true);message="继续探索"
	_drive_joystick();interactions.active_perception={};_update_visuals()
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if OS.has_feature("android") and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
			if play_ready:set_paused(true)
			return
		var mapping:Dictionary={KEY_E:"observe",KEY_F:"sniff",KEY_L:"listen",KEY_T:"touch_water",KEY_K:"knowledge",KEY_F5:"save",KEY_ESCAPE:"pause"}
		if event.physical_keycode in mapping:perform_action(mapping[event.physical_keycode]);return
		if event.keycode==KEY_F1:debug.visible=not debug.visible
		if event.keycode==KEY_F2:debug_hud=not debug_hud
		if event.keycode==KEY_TAB:cycle_target()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and play_ready and not paused_world:
		if overlay.blocks_point(event.position):return
		var world_point:=get_global_mouse_position()
		if player.position.distance_to(world_point)<=65 and stream.water_contains(world_point):perform_action("touch_water")
		else:select_world_point(world_point)
	if event is InputEventScreenTouch and event.pressed and not event.canceled and play_ready and not paused_world and not knowledge_open and not overlay.blocks_point(event.position):
		select_world_point(get_viewport().canvas_transform.affine_inverse()*event.position)
func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_GO_BACK_REQUEST]:
		if play_ready:set_paused(true)
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		if OS.has_feature("android"):
			if play_ready:set_paused(true)
			return
		if play_ready:
			gesture.suspend();overlay.clear_presses()
			if not store.read_only and not save_now():return
			_dump_performance()
		_closing=true;_finish_exit()
func _finish_exit()->void:
	get_tree().quit()

func _exit_tree()->void:
	_finish_autosave(true)
	if play_ready and not _closing and auto_save and is_instance_valid(player):save_now()
	if gesture!=null:gesture.suspend()
	for action:String in ["ui_left","ui_right","ui_up","ui_down"]:Input.action_release(action)
	for axis:int in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var event:=InputEventJoypadMotion.new();event.device=99;event.axis=axis;event.axis_value=0;Input.parse_input_event(event)
	for binding:Dictionary in _added_inputs:InputMap.action_erase_event(binding.action,binding.event)
	for action:String in _dead_zones:InputMap.action_set_deadzone(action,_dead_zones[action])
	super._exit_tree()

func _dump_performance()->void:
	if not OS.is_debug_build():return
	var path:="user://fox_world_m5/b2r1/debug_performance.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"scope":"debug build actual foreground wall-clock; first1s after start/resume separate; bounded54000 samples","frame_ms":_perf_samples,"resume_frame_ms":_resume_gaps,"max_foreground_ms":_perf_max,"over50":_perf_slow,"stats":exploration.stats(),"texture_memory_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"static_memory_bytes":OS.get_static_memory_usage(),"node_count":get_tree().get_node_count(),"metrics":metrics},"",true,true))
func _write_probe()->void:
	if not play_ready:return
	var buttons:Dictionary={}
	for key:String in overlay.buttons:
		var rect:Rect2=overlay.buttons[key].get_global_rect();buttons[key]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	var sense:Rect2=overlay.sense_button.get_global_rect()
	var screen:=get_viewport().get_screen_transform()
	var path:="user://fox_world_m5/b2r1/runtime_probe.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"version":1,"pid":OS.get_process_id(),"ticks_ms":Time.get_ticks_msec(),"session_id":exploration.get_session_id(),"fox_position":[player.position.x,player.position.y],"stats":exploration.stats(),"paused":paused_world,"read_only":store.read_only,"save_status":store.last_result,"sense_active":gesture.active,"sense_toggle":gesture.toggled,"sense_owner":gesture.owner,"joystick_owner":overlay.joystick.finger,"joystick_direction":[overlay.joystick.direction.x,overlay.joystick.direction.y],"focused_id":focused_id,"stationary_seconds":stationary_seconds,"message":message,"viewport":[get_viewport_rect().size.x,get_viewport_rect().size.y],"screen_transform":[screen.x.x,screen.x.y,screen.y.x,screen.y.y,screen.origin.x,screen.origin.y],"sense_rect":[sense.position.x,sense.position.y,sense.size.x,sense.size.y],"joystick_center":[overlay.joystick.center.x,overlay.joystick.center.y],"joystick_radius":overlay.joystick.radius,"buttons":buttons,"frame_samples":_perf_samples.size(),"max_foreground_ms":_perf_max,"over50":_perf_slow,"last_action":metrics.get("last_action",{}),"last_sense_release":gesture.last_release,"texture_memory_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"node_count":get_tree().get_node_count()},"",true,true))

func select_world_point(point:Vector2)->void:
	var chosen:="";var best:=-INF
	for entity_id:String in descriptors:
		if not sprites.has(entity_id) or not interactions.eligible(entity_id,player.position,125):continue
		var sprite:Sprite2D=sprites[entity_id]
		if sprite.get_rect().has_point(sprite.to_local(point)) and roots[entity_id].position.y>best:chosen=entity_id;best=roots[entity_id].position.y
	if not chosen.is_empty():focused_id=chosen;_focus_locked=true;message=target_name(chosen)+" · 可停留观察"
func cycle_target()->void:
	var available:Array[String]=[]
	for entity_id:String in descriptors:
		if interactions.eligible(entity_id,player.position,125):available.append(entity_id)
	available.sort()
	if available.is_empty():return
	focused_id=available[(available.find(focused_id)+1)%available.size()];_focus_locked=true;message=target_name(focused_id)+" · 可停留观察"
func finish_knowledge()->Dictionary:
	if not knowledge_open:return {"ok":false,"reason":"no_active_exploration"}
	var result:=knowledge.complete(_knowledge_ticket,true)
	if result.ok:close_knowledge();_update_visuals();message="这一生命的理解已保留";save_now()
	else:message="可以再慢慢读一会儿，自由返回"
	return result
func close_knowledge()->void:
	if knowledge==null:return
	knowledge.cancel_all();_knowledge_ticket="";knowledge_open=false;overlay.hide_knowledge()
	overlay.clear_presses();gesture.resume();_last_physics=player.position
	if play_ready and not paused_world:player.set_physics_process(true)

func _animate_colours(delta:float)->void:
	for entity_id:String in _color_pending.keys():
		var target:float=_colors[entity_id]
		var amount:=advance_pigment(entity_id,target,delta)
		if is_equal_approx(amount,target):amount=target
		_visible_colors[entity_id]=amount
		if sprites.has(entity_id):sprites[entity_id].material.set_shader_parameter("color_strength",amount)
		else:stream.surface.material.set_shader_parameter("color_strength",amount)
		metrics.render_updates+=1
		if is_equal_approx(amount,target):_color_pending.erase(entity_id)

func _session_contracts() -> B2ExplorationContracts:
	return B2ExplorationContracts.new()

func _new_exploration(configuration:B2ExplorationContracts)->B2ExplorationSession:
	return B2ExplorationSession.new(configuration)

func advance_pigment(id:String,target:float,delta:float)->float:
	return move_toward(float(_visible_colors.get(id,0.0)),target,maxf(0,delta)*.65)
