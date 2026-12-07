extends "res://scenes/fox_world_m5/c2/forest.gd"
const ARCHIVE=preload("res://scripts/core/fox_world/seven/world_store.gd")
var archive:=ARCHIVE.new()
var visits:Array=[]
var samples:Dictionary={}
var next_order:=0
var last_sample:=Vector2.ZERO
var awakened:=false
var waking:=false
var wake_layer:CanvasLayer
var frozen_readonly:=false
var return_button:Button
var pause_card:PanelContainer

func _ready()->void:
	await _initialize_forest()
	var curtain := get_tree().root.get_node_or_null("ForestEntryCurtain")
	if curtain:curtain.queue_free()

func _initialize_forest()->void:
	frozen_readonly=get_tree().has_meta("frozen_world_parts")
	if frozen_readonly:
		auto_save=false
		save_folder="v3_readonly"
		save_slot="frozen_view"
	await super._ready()
	if not resident_ready:return
	get_window().title="洄 HUI · 狐狸森林"
	for id in ATLAS.data.anchors:
		samples[id]=[]
	_place_clearing()
	_build_guests()
	install_final_plate()
	install_tree_study()
	preload("res://scenes/zhiwei/regional_notes.gd").new().mount(self)
	ground.base_material.set_shader_parameter("edge_feather_px",360.)
	ground.base_material.set_shader_parameter("paper_coverage",.42)
	if frozen_readonly:
		store.read_only=true
		archive.protected_slot=true
		var state:Dictionary=archive.validate_parts(get_tree().get_meta("frozen_world_parts",{}),exploration.contracts)
		if state.is_empty() or not exploration.restore(state.creek_v3):
			set_meta("frozen_world_error",true)
			process_mode=Node.PROCESS_MODE_DISABLED
			return
		_restore_frozen(state)
		return
	var slot:=BOOK.current_slot()
	if slot.is_empty():
		archive.protected_slot=true
		store.read_only=true
		set_paused(true)
		message="旅程索引异常，存档已保护。请返回星盘查看已收藏的画卷。"
		return
	archive.directory=slot
	add_child(preload("res://scenes/fox_world/seven/field_cards.gd").new())
	install_return()
	var state:=archive.load_world(exploration.contracts)
	store.read_only=archive.protected_slot
	if not state.is_empty():
		if not exploration.restore(state.creek_v3):
			archive.protected_slot=true
			store.read_only=true
			set_paused(true)
			return
		var w:Dictionary=state.world
		player.position=w.position
		player.direction=w.direction
		visits=w.visits.duplicate()
		exploration.reload_events(w.region_events)
		exploration.local_region=w.region_id
		for id in samples:
			samples[id]=state[id]
			next_order+=state[id].size()
		ground.restore_cells(exploration.path_cells())
		squirrel.restore_resident(state.creek_v3.animal_states,state.creek_v3.world_time.elapsed_seconds,state.creek_v3.world_seed)
		for id in sound_sites:
			if exploration.heard_source(sound_sites[id].entity,id):hearings[id]=true
		_update_visuals(true)
		camera.reset_smoothing()
		awakened=true
		_last_physics=player.position
	elif archive.protected_slot:
		set_paused(true)
		message="存档已保护，仅供只读查看"
	else:
		_begin_awakening()
	last_sample=player.position
	if next_order>0:
		for rows:Array in samples.values():
			if not rows.is_empty() and rows.back()[0]==next_order-1:
				last_sample=rows.back()[1]
				break

var sequence:Control
var hidden_layers:Array[CanvasLayer]=[]

func _begin_awakening()->void:
	waking=true
	player.set_physics_process(false)
	player.color_strength=.12
	player.update_layers()
	for item in get_tree().root.find_children("*","CanvasLayer",true,false):
		if item.visible:
			hidden_layers.append(item)
			item.hide()
	overlay.clear_presses()
	overlay.set_process_input(false)
	overlay.joystick.set_process_input(false)
	overlay.sense_button.set_process_input(false)
	wake_layer=CanvasLayer.new()
	wake_layer.layer=80
	add_child(wake_layer)
	sequence=preload("res://scenes/fox_world/seven/awakening.gd").new()
	wake_layer.add_child(sequence)
	sequence.mount(self)

func _process(delta:float)->void:
	if frozen_readonly:return
	if is_instance_valid(pause_card):pause_card.visible=paused_world and not knowledge_open and not returning
	if waking:return
	super._process(delta)

func _wake()->void:
	if waking:sequence.finish(true)

func _complete_awakening()->void:
	if not waking:return
	player.color_strength=1.
	player.change("idle")
	player.update_layers()
	awakened=true
	waking=false
	wake_layer.queue_free()
	for item in hidden_layers:
		if is_instance_valid(item):item.show()
	hidden_layers.clear()
	overlay.set_process_input(true)
	overlay.joystick.set_process_input(true)
	overlay.sense_button.set_process_input(true)
	overlay.clear_presses()
	player.set_physics_process(not paused_world)
	if "den" not in visits:visits.append("den")
	overlay.modulate.a=0.
	create_tween().tween_property(overlay,"modulate:a",1.,.55)
	message="慢慢走进森林"
	if not save_now():push_warning("Awakening checkpoint unavailable")
	print("HUI_FOREST_AWAKE")

func _path_cell(_cell:Dictionary)->void:
	metrics.path_samples+=1

func _physics_process(delta:float)->void:
	if frozen_readonly:return
	if not awakened:return
	super._physics_process(delta)
	if paused_world or _closing or knowledge_open:return
	var p:Vector2=player.position
	var id:=ARCHIVE.region(p)
	if id.is_empty():return
	exploration.local_region=id
	for guest in field_guests:guest.experience(p,exploration.elapsed_world_seconds(),delta)
	update_reading_marks(p)
	if id not in visits:visits.append(id)
	if stationary_seconds>=.35:
		capture_region_study(id)
	if last_sample.distance_to(p)<18:return
	last_sample=p
	samples[id].append([next_order,p])
	next_order+=1

func save_now()->bool:
	if frozen_readonly or returning:return false
	if not awakened or archive.protected_slot:return false
	_checkpoint()
	var parts:=samples.duplicate()
	parts.world={"position":player.position,"region_id":ARCHIVE.region(player.position),"direction":int(player.direction),"awakened":true,"region_events":exploration.region_events.duplicate(true),"visits":visits.duplicate()}
	parts.creek_v3=exploration.snapshot()
	var ok:=archive.commit(parts,exploration.contracts)
	message="探索已保存" if ok else "保存失败，上一代探索已保留"
	return ok

func home_after_release()->bool:
	get_tree().set_meta("return_to_navigation",true)
	return true

func perform_action(verb:String)->Dictionary:
	if frozen_readonly:return {"ok":false,"reason":"frozen_readonly"}
	if returning:return {"ok":false,"reason":"returning"}
	if not awakened and verb=="exit":
		_closing=true
		_finish_exit()
		return {"ok":true}
	if not awakened and verb!="pause":return {"ok":false,"reason":"awakening"}
	if verb=="knowledge" and focused_id==TREE_STUDY.data.entity_id:return enter_tree_study()
	if verb=="knowledge" and has_node("regional_knowledge") and get_node("regional_knowledge").open_for_target(focused_id):return {"ok":true}
	return super.perform_action(verb)
func _new_exploration(configuration:B2ExplorationContracts)->B2ExplorationSession:
	return preload("res://scripts/core/fox_world/seven/region_session.gd").new(configuration)

func ancient_target(id:String)->bool:
	return super.ancient_target(id) or id.begins_with("habitat.ancient_grove.b1_ancient_01.")

const SPECIMENS = preload("res://data/fox_world_m5/c2/specimens.json")
const SPECIMEN_INK = preload("res://scenes/fox_world/seven/specimen.gdshader")

func fit_specimen(sprite:Sprite2D,kind:String,height:float)->void:
	var prefix:="res://assets/fox_world/specimens/"+kind
	sprite.texture=load(prefix+".png")
	sprite.centered=false
	sprite.offset=Vector2(-256,-485)
	sprite.scale=Vector2.ONE*height/465.
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ink:=ShaderMaterial.new()
	ink.shader=SPECIMEN_INK
	ink.set_shader_parameter("line_texture",load(prefix+"_line.png"))
	ink.set_shader_parameter("mask_texture",load(prefix+"_mask.png"))
	sprite.material=ink

func bind_habitat(_region:String,row:Array,source:String,body:Node2D,sprite:Sprite2D)->void:
	if source.ends_with("r_019") or descriptors.get(source,{}).get("asset_id","")=="hui.m4b.x01.fern.v1":
		var old_height := sprite.texture.get_height()*sprite.scale.y
		sprite.texture = preload("res://assets/fox_world/seven_art/fern.png")
		sprite.offset = Vector2(-160,-222)
		sprite.scale = Vector2.ONE * minf(old_height/220.,.4)
		sprite.material.set_shader_parameter("line_texture",preload("res://assets/fox_world/seven_art/fern_line.png"))
		sprite.material.set_shader_parameter("mask_texture",preload("res://assets/fox_world/seven_art/fern_mask.png"))
		sprite.material.set_shader_parameter("texture_size",sprite.texture.get_size())
	sprite.material.set_shader_parameter("color_strength",.065)
	var feature:=""
	for site:Array in SPECIMENS.data.get(_region,[]):
		if row[0]==site[0] and row[1]==site[1] and row[2]==site[2]:
			feature=site[3]
			fit_specimen(sprite,feature,site[4])
			if int(row[1])>150:sprite.flip_h=true
			break
	apply_plate_art(sprite,source,_region)
	if body is StaticBody2D or source==ANCIENT or feature=="schist":
		var foot_shadow:=preload("res://scenes/fox_world/seven/foot_shadow.gd").new()
		foot_shadow.span=clampf(sprite.texture.get_width()*absf(sprite.scale.x)*.12,12.,54.)
		foot_shadow.z_index=-1
		body.add_child(foot_shadow)
	var point:=body.global_position
	var area:=ARCHIVE.region(point)
	var id:=ARCHIVE.habitat_id(_region,row)
	var asset:Dictionary=descriptors.get(source,{})
	if asset.is_empty() or area.is_empty():return
	if not FLORA.has(asset.asset_id) and source!=ANCIENT and feature=="":return
	descriptors[id]={"region_id":area,"position":point,"asset_id":asset.asset_id,"name":asset.name,"enabled":true,"actions":["observe","sniff"],"senses":["scent","hearing"]}
	if feature=="schist":descriptors[id].position=point+Vector2(0,30)
	if feature!="":
		descriptors[id].name={"schist":"层叠的岩脊","bells":"风里的花序","deadwood":"落木与蕨","perch":"苔枝"}[feature]
		if not FLORA.has(asset.asset_id):descriptors[id].actions=["observe"]
	roots[id]=body
	sprites[id]=sprite
	sprite.material.set_shader_parameter("color_strength",0.)
	if FLORA.has(asset.asset_id):
		plants[id]=FLORA[asset.asset_id]
		resting_angles[id]=sprite.rotation

func apply_plate_art(sprite:Sprite2D,source:String,region:String)->void:
	var kind:=""
	var height:=0.
	var response:=1.
	var index:=int(source.get_slice("r_",1)) if source.contains("r_") else 0
	if source==ANCIENT:
		kind="hero";height=560.
	elif index in [1,2,3,4,5,7,8,9,10,12,15,17,18]:
		kind="canopy" if region=="bird_wood" else "oak";height=192.+float(index%3)*28.
	elif index in [11,13,14,16]:
		kind="pine";height=164.+float(index%3)*23.
	elif index in [25,30,31,36,37,41,47]:
		kind="stone";height=68. if index in [30,36,41,47] else 29.;response=0.
	elif index in [23,28,29,34,35]:
		kind="wildflowers";height=49.
	elif index in [39,45,43,49]:
		kind="shrub";height=68.
	elif index in [26,27,32,33,38]:
		kind="reeds";height=34.
	else:return
	var prefix:="res://assets/fox_world/approved210/"+kind+"_"
	sprite.texture=load(prefix+"color.png")
	sprite.centered=false
	sprite.offset=-sprite.texture.get_size()*Vector2(.5,.95)
	sprite.scale=Vector2.ONE*height/sprite.texture.get_height()
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scenes/fox_world/seven/plate_specimen.gdshader")
	ink.set_shader_parameter("line_texture",load(prefix+"line.png"))
	ink.set_shader_parameter("mask_texture",load(prefix+"mask.png"))
	ink.set_shader_parameter("response",response)
	sprite.material=ink

func _place_clearing()->void:
	var floor_art:=preload("res://scenes/fox_world/seven/resting_meadow.gd").new()
	floor_art.name="woodland_resting_ground"
	floor_art.position=player.position
	floor_art.z_index=-14
	add_child(floor_art)
	camera.ignore_rotation = true
	player.z_index = 0
	var margin:=Sprite2D.new()
	fit_specimen(margin,"rushes",118.)
	margin.position=Vector2(1498,919)
	margin.material.set_shader_parameter("color_strength",.075)
	actors.add_child(margin)
func region_caption()->String:
	var id:=ARCHIVE.region(player.position)
	for row in ARCHIVE.REGIONS.data.regions:
		if row.region_id==id:return "洄 HUI · "+str(row.name_zh)
	return "洄 HUI · 森林"

func configure_sound_sites()->Dictionary:
	var sites:=SOURCES.duplicate(true)
	var locations:Dictionary=preload("res://data/fox_world_m5/c2/sound_sites.json").data
	for id in locations:
		var row:Array=locations[id]
		var spec:Dictionary=SOURCES[row[0]].duplicate()
		spec.entity="voice."+id
		spec.at=Vector2(row[1],row[2])
		sites[id]=spec
	return sites
func rejection(id:String,site:String,verb:String)->String:
	if id.begins_with("habitat.") and descriptors[id].region_id!=ARCHIVE.region(player.position):
		return "out_of_range_or_occluded"
	return super.rejection(id,site,verb)

func set_paused(value:bool)->void:
	if waking and is_instance_valid(sequence):
		sequence.suspend(value)
		return
	super.set_paused(value)
	if not awakened and is_instance_valid(player):player.set_physics_process(false)

var pigment_transitions:Dictionary={}
func advance_pigment(id:String,target:float,delta:float)->float:
	var clock:Dictionary=pigment_transitions.get(id,{})
	if clock.get("target",-1.)!=target:
		var duration:=.65 if target<.30 else 1.05 if target<.4 else 1.55
		clock={"start":float(_visible_colors.get(id,0.)),"target":target,"time":0.,"duration":duration}
		pigment_transitions[id]=clock
	clock.time=minf(clock.duration,clock.time+maxf(delta,0.))
	var t:=smoothstep(0.,clock.duration,clock.time)
	if clock.time>=clock.duration:
		pigment_transitions.erase(id)
		return target
	return lerpf(clock.start,target,t)

const MARGINS = [
	["deadwood",-2850,-933,104],
	["bells",-1568,-55,70],["bells",-120,582,93],["rushes",458,844,75],
	["perch",338,-1035,168],["deadwood",2070,-819,115],
	["schist",2990,984,132],["schist",4195,321,186],["rushes",2388,286,86]]
var margin_art:Array[Sprite2D]=[]
var guest_labels:Dictionary={}
var field_guests:Array[Sprite2D]=[]
var reading_marks:Dictionary={}
func _build_guests()->void:
	for entry:Array in MARGINS:
		var edge:=Sprite2D.new()
		fit_specimen(edge,entry[0],entry[3])
		edge.position=Vector2(entry[1],entry[2])
		edge.material.set_shader_parameter("color_strength",.068)
		actors.add_child(edge)
		margin_art.append(edge)
	exploration.discovery.connect(_witness_guest)
	var roster:Dictionary=preload("res://data/fox_world_m5/c2/field_life.json").data
	for id:String in roster:
		var guest:=preload("res://scenes/fox_world/seven/field_guest.gd").new()
		if guest.setup(id,roster[id],manager._pack):
			guest.name=id.replace(".","_")
			actors.add_child(guest)
			field_guests.append(guest)
			guest_labels[guest]=roster[id].species
		else:
			guest.free()
			push_error("Missing field guest "+id)
	var topics:Dictionary=preload("res://data/fox_world_m5/c2/field_topics.json").data
	var water_id:String=_placement("stream").entity_instance_id
	topics=topics.duplicate()
	topics[water_id]="creek.flow"
	for id:String in topics:
		if descriptors.has(id):descriptors[id].knowledge_topic=topics[id]
	for topic:String in manager.contracts.knowledge_entries:
		for id:String in manager.contracts.knowledge_entries[topic].get("entity_ids",[]):
			if not descriptors.has(id) or manager.contracts.verified_pair(id,topic).is_empty() or reading_marks.has(id):continue
			var star:=Polygon2D.new()
			star.polygon=PackedVector2Array([Vector2(0,-7),Vector2(1.5,-1.6),Vector2(5,0),Vector2(1.5,1.6),Vector2(0,7),Vector2(-1.5,1.6),Vector2(-5,0),Vector2(-1.5,-1.6)])
			star.color=Color("#c3a367")
			star.position=Vector2(descriptors[id].position)+Vector2(14,-26)
			star.z_index=10
			add_child(star)
			reading_marks[id]=star

func update_reading_marks(foot:Vector2)->void:
	for id:String in reading_marks:
		var mark:Polygon2D=reading_marks[id]
		var d:=foot.distance_to(mark.position)
		mark.visible=d<480.
		if bark_note and id==TREE_STUDY.data.entity_id:
			bark_note.visible=d<116 and not paused_world and exploration.has_contact(id,"observe")
			if not bark_note.visible and bark_expanded:
				bark_expanded=false
				bark_note.text="察看外树皮"
		mark.scale=Vector2.ONE if exploration.has_knowledge(id) else Vector2.ONE*(1.+.08*sin(Time.get_ticks_msec()*.002))
		mark.modulate.a=.52 if exploration.has_knowledge(id) else lerpf(.94,.24,smoothstep(65.,480.,d))

func _witness_guest(channel:String,id:String)->void:
	if channel!="contact" or not id.begins_with("habitat.") or not exploration.has_contact(id,"observe"):return
	for guest in field_guests:
		if guest.visible and guest.position.distance_to(player.position)<110. and _line_clear(player.position,guest.position,id):
			exploration.note_witnessed_once(id,"目击："+str(guest_labels[guest]))

func _discovery(channel:String,id:String)->void:
	if channel=="hearing":
		var source:=id.trim_prefix("voice.")
		if sound_sites.has(source):
			message={"wind":"风从林隙里穿过","leaves":"近处的叶子轻轻相擦","bird":"枝上又传来一声鸣叫","stream":"听见了岸边的流水"}.get(sound_sites[source].kind,"听清了声音的来处")
			return
	super._discovery(channel,id)
const TREE_STUDY = preload("res://data/zhiwei/tree_water.json")
const STUDY_PLATE = preload("res://scenes/zhiwei/tree_plate.gd")
var study_layer:CanvasLayer
var study_tween:Tween
var previous_zoom:Vector2
var previous_offset:Vector2

func install_tree_study()->void:
	var id:String=TREE_STUDY.data.entity_id
	if not exploration.tree_unit_available() or not descriptors.has(id):return
	var star:=Polygon2D.new()
	star.polygon=PackedVector2Array([Vector2(0,-7),Vector2(1.5,-1.6),Vector2(5,0),Vector2(1.5,1.6),Vector2(0,7),Vector2(-1.5,1.6),Vector2(-5,0),Vector2(-1.5,-1.6)])
	star.color=Color("#b69855")
	star.position=Vector2(descriptors[id].position)+Vector2(14,-28)
	star.z_index=10
	add_child(star)
	reading_marks[id]=star
	build_bark_note(id)

func enter_tree_study()->Dictionary:
	var id:String=TREE_STUDY.data.entity_id
	if not exploration.tree_unit_available():return {"ok":false,"reason":"pending_human_confirmation"}
	if paused_world or knowledge_open or not interactions.eligible(id,player.position,115):return {"ok":false,"reason":"unavailable"}
	if not exploration.has_contact(id,"observe"):
		message="先停下，看看树根。"
		return {"ok":false,"reason":"observe_first"}
	knowledge_open=true
	gesture.suspend()
	overlay.clear_presses()
	overlay.hide()
	player.set_physics_process(false)
	previous_zoom=camera.zoom
	previous_offset=camera.offset
	study_tween=create_tween().set_parallel(true)
	study_tween.tween_property(camera,"zoom",previous_zoom*1.18,.62)
	study_tween.tween_property(camera,"offset",previous_offset+(Vector2(descriptors[id].position)-player.position)*.52+Vector2(0,-65),.62)
	study_tween.chain().tween_callback(show_tree_plate)
	return {"ok":true}

func show_tree_plate()->void:
	if not knowledge_open:return
	study_layer=CanvasLayer.new()
	study_layer.layer=72
	add_child(study_layer)
	var view:=STUDY_PLATE.new()
	study_layer.add_child(view)
	view.observed.connect(record_tree_part)
	view.watched.connect(record_tree_part.bind(TREE_STUDY.data.completion.watch))
	view.leave.connect(close_knowledge)
	view.journal_requested.connect(func():view.show_journal(exploration.tree_observations()))

func record_tree_part(part:String)->void:
	if knowledge_open and is_instance_valid(study_layer):
		exploration.observe_structure(part)

func close_knowledge()->void:
	var was_study:=knowledge_open and study_tween!=null
	if was_study:
		study_tween.kill()
		study_tween=null
		camera.zoom=previous_zoom
		camera.offset=previous_offset
		if is_instance_valid(study_layer):study_layer.queue_free()
		study_layer=null
		overlay.show()
	super.close_knowledge()
	if was_study:
		_update_visuals()
		save_now()
var bark_note:Button
var bark_expanded:=false

func build_bark_note(id:String)->void:
	bark_note=Button.new()
	bark_note.flat=true
	bark_note.visible=false
	bark_note.position=Vector2(descriptors[id].position)+Vector2(20,-58)
	bark_note.z_index=11
	bark_note.add_theme_color_override("font_color",Color("#59482e"))
	bark_note.text="察看外树皮"
	add_child(bark_note)
	bark_note.pressed.connect(func():
		if knowledge_open or paused_world or not interactions.eligible(id,player.position,115):return
		bark_expanded=not bark_expanded
		bark_note.text="外树皮保护着里面的组织。　收起" if bark_expanded else "察看外树皮"
		if bark_expanded:exploration.observe_structure("bark")
	)
func _update_visuals(snap:bool=false)->void:
	pass

func install_final_plate()->void:
	for art in get_children():
		if art is Node2D and art!=actors and art!=player and art!=camera and art!=squirrel:
			art.hide()
	for actor in actors.get_children():
		if actor!=player and actor!=squirrel and not (actor is Sprite2D and actor in field_guests):
			actor.hide()
	var plate := Sprite2D.new()
	plate.name = "ForestPanorama"
	plate.texture = preload("res://assets/fox_world/final_plate/forest_panorama_repaint.png")
	plate.centered = false
	var area := Rect2()
	for region:Dictionary in ARCHIVE.REGIONS.data.regions:
		var b:Array = region.bounds
		var rect := Rect2(b[0], b[1], b[2], b[3])
		area = area.merge(rect) if area.has_area() else rect
	plate.position = area.position
	plate.scale = area.size / plate.texture.get_size()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plate.z_index = -5
	var motion := ShaderMaterial.new()
	motion.shader = preload("res://scenes/fox_world/seven/final_plate.gdshader")
	motion.set_shader_parameter("motion", preload("res://assets/fox_world/final_plate/panorama_motion.png"))
	plate.material = motion
	add_child(plate)
	install_panorama_obstacles()

func _animate_colours(_delta:float)->void:
	pass
const BOOK=preload("res://scripts/core/return_life/volumes.gd")
var returning:=false
func install_return()->void:
	var button:=Button.new()
	return_button=button
	button.text="正式洄归"
	button.icon=preload("res://assets/ui/knowledge_hud/return.svg")
	button.custom_minimum_size=Vector2(160,48)
	button.position=Vector2(20,90)
	button.hide()
	pause_card=PanelContainer.new()
	overlay.add_child(pause_card)
	pause_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_card.offset_left=-174
	pause_card.offset_right=174
	pause_card.offset_top=-137
	pause_card.offset_bottom=137
	var backing:=StyleBoxFlat.new()
	backing.bg_color=Color("#f2ead7")
	backing.set_corner_radius_all(12)
	pause_card.add_theme_stylebox_override("panel",backing)
	var actions:=VBoxContainer.new()
	actions.alignment=BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",12)
	pause_card.add_child(actions)
	var heading:=ChapterStyle.label(19)
	heading.text="已暂停 · 可继续，或保存退出"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	actions.add_child(heading)
	for caption in ["继续探索","保存退出"]:
		var action:=Button.new()
		action.text=caption
		action.icon=preload("res://assets/ui/knowledge_hud/resume.svg") if caption=="继续探索" else preload("res://assets/ui/knowledge_hud/save.svg")
		action.flat=caption=="保存退出"
		if action.flat:action.add_theme_color_override("font_color",Color("#40524a"))
		action.custom_minimum_size=Vector2(250,48)
		actions.add_child(action)
		if caption=="继续探索":action.pressed.connect(func():set_paused(false))
		else:action.pressed.connect(func():perform_action("exit"))
	button.flat=true
	button.add_theme_color_override("font_color",Color("#70543a"))
	actions.add_child(button)
	button.show()
	pause_card.hide()
	var confirm:=ConfirmationDialog.new()
	confirm.title="此生，是否已足够？"
	confirm.dialog_text="洄归后，这段经历将被留存。你可以回看此生，也可以开启新的旅程。"
	confirm.ok_button_text="洄归"
	confirm.cancel_button_text="继续此生"
	add_child(confirm)
	button.pressed.connect(func():if awakened and not returning and not knowledge_open:confirm.popup_centered())
	confirm.confirmed.connect(return_life)
func return_life()->void:
	if returning or not awakened or not save_now():return
	var frozen_parts:Dictionary=archive.load_world(exploration.contracts).duplicate(true)
	if frozen_parts.is_empty():return
	returning=true
	var ordered:Array=[]
	for records:Array in samples.values():ordered.append_array(records)
	ordered.sort_custom(func(a,b):return a[0]<b[0])
	var points:Array=[]
	for sample in ordered:points.append(sample[1])
	var events:Array=exploration.region_events.duplicate(true)
	events.append_array(exploration.snapshot().experience_records)
	var frozen_visits:Array=visits.duplicate()
	set_paused(true)
	overlay.hide()
	var ceremony:=preload("res://scenes/return_life/ceremony.gd").new()
	add_child(ceremony)
	ceremony.begin(self)
	var before:Vector2=camera.zoom
	var retreat:=create_tween()
	retreat.tween_property(camera,"zoom",before*.63,2.8).set_trans(Tween.TRANS_SINE)
	await retreat.finished
	ceremony.stage_label.hide()
	await RenderingServer.frame_post_draw
	var frame:=get_viewport().get_texture().get_image()
	var final_rect:=captured_world_rect(Rect2(Vector2.ZERO,Vector2(frame.get_size())),Vector2(frame.get_size()))
	ceremony.stage_label.show()
	await ceremony.play_recollection(frozen_visits,frame,archive.directory)
	var journey_id:String=exploration.get_session_id()+archive.directory
	var volume_existed:=not BOOK.read_volume(journey_id.sha256_text()).is_empty()
	var key:=BOOK.publish("赤狐","七区域森林",points,events,frozen_visits,frame,journey_id)
	if not key.is_empty():
		BOOK.write_frozen_world(key,frozen_parts)
		for region:String in frozen_visits:
			var picture:=archive.directory+"/studies/"+region+".jpg"
			var dest:=BOOK.ROOT+"/"+key+"/"+region+".jpg"
			if FileAccess.file_exists(picture) and not FileAccess.file_exists(dest):DirAccess.copy_absolute(picture,dest)
		if not volume_existed:seal_view_geometry(key,frozen_visits,final_rect)
		var marker:=FileAccess.open(archive.directory+"/returned.tmp",FileAccess.WRITE)
		if marker:
			marker.store_string(key)
			marker.close()
			if DirAccess.rename_absolute(archive.directory+"/returned.tmp",archive.directory+"/returned")==OK:
				ceremony.queue_free()
				await release_return_audio()
				get_tree().set_meta("returned_volume",key)
				get_tree().change_scene_to_file("res://scenes/return_life/gallery.tscn")
				return
	ceremony.restore_sound()
	ceremony.queue_free()
	camera.zoom=before
	overlay.show()
	returning=false
	message="画卷尚未收好；当前旅程仍保留。"
var view_studies_pending:Dictionary={}
func capture_region_study(region:String)->void:
	if returning or view_studies_pending.has(region):return
	var path:=archive.directory+"/studies/"+region+".jpg"
	if FileAccess.file_exists(path):
		view_studies_pending[region]=true
		return
	view_studies_pending[region]=true
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or paused_world or knowledge_open or returning or ARCHIVE.region(player.position)!=region:
		view_studies_pending.erase(region)
		return
	var shot:=get_viewport().get_texture().get_image()
	if shot==null or shot.is_empty():return
	var extent:=Vector2(shot.get_size())
	var crop:=Rect2i(extent*Vector2(.16,.15),extent*Vector2(.64,.55))
	var part:=shot.get_region(crop)
	part.resize(520,310,Image.INTERPOLATE_LANCZOS)
	if DirAccess.make_dir_recursive_absolute(archive.directory+"/studies")==OK:
		if part.save_jpg(path,.88)==OK:
			var geometry:=FileAccess.open(path+".view.bin",FileAccess.WRITE)
			if geometry:
				geometry.store_var({"version":1,"region":region,"world_rect":captured_world_rect(Rect2(crop),extent),"image_sha256":FileAccess.get_sha256(path)})
				geometry.close()
			return
	view_studies_pending.erase(region)
func release_return_audio()->void:
	var refs:Array[WeakRef]=[]
	var voices:Array=[water_voice,drink_voice,listen_audio]
	for entry:Dictionary in emitters.values():voices.append(entry.voice)
	for voice in voices:
		if voice.has_stream_playback():refs.append(weakref(voice.get_stream_playback()))
		voice.stop()
		voice.stream=null
	emitters.clear()
	var start:=Time.get_ticks_msec()
	var held:=refs.size()
	while held>0 and Time.get_ticks_msec()-start<2000:
		await get_tree().process_frame
		held=0
		for ref in refs:
			if ref.get_ref()!=null:held+=1
	print("RETURN_AUDIO voices=",voices.size()," watched=",refs.size()," remaining=",held)
	if held>0:push_warning("Return audio playback release exceeded two seconds")

func _restore_frozen(state:Dictionary)->void:
	var world:Dictionary=state.world
	player.position=world.position
	player.direction=world.direction
	visits=world.visits.duplicate()
	exploration.reload_events(world.region_events)
	exploration.local_region=world.region_id
	for id in samples:
		samples[id]=state[id].duplicate(true)
		next_order+=samples[id].size()
	ground.restore_cells(exploration.path_cells())
	squirrel.restore_resident(state.creek_v3.animal_states,state.creek_v3.world_time.elapsed_seconds,state.creek_v3.world_seed)
	for id in sound_sites:
		if exploration.heard_source(sound_sites[id].entity,id):hearings[id]=true
	_update_visuals(true)
	player.set_physics_process(false)
	awakened=true
	for node in find_children("*","CanvasLayer",true,false):node.hide()
	for node in find_children("*","AudioStreamPlayer",true,false):node.stop()
	for node in find_children("*","AudioStreamPlayer2D",true,false):node.stop()
	camera.reset_smoothing()
	set_meta("frozen_world_ready",true)
	process_mode=Node.PROCESS_MODE_DISABLED

# Image coordinates are converted through the captured viewport transform; legacy
# photographs without this optional metadata never receive guessed positions.
func captured_world_rect(pixel_rect:Rect2,image_size:Vector2)->Rect2:
	var logical_size:=get_viewport().get_visible_rect().size
	var inverse:=get_viewport().get_canvas_transform().affine_inverse()
	var first:Vector2=inverse*(pixel_rect.position/image_size*logical_size)
	var last:Vector2=inverse*(pixel_rect.end/image_size*logical_size)
	return Rect2(first,last-first)

func seal_view_geometry(key:String,ordered_visits:Array,final_rect:Rect2)->void:
	var frames:Array=[]
	for region:String in ordered_visits:
		var photo:=archive.directory+"/studies/"+region+".jpg"
		var metadata:=photo+".view.bin"
		if not FileAccess.file_exists(metadata):continue
		var file:=FileAccess.open(metadata,FileAccess.READ)
		if not file or file.get_length()>4096:continue
		var row:Variant=file.get_var(false)
		if not row is Dictionary or row.get("version")!=1 or row.get("region")!=region:continue
		if not row.get("world_rect") is Rect2 or row.get("image_sha256")!=FileAccess.get_sha256(photo):continue
		frames.append({"file":region+".jpg","world_rect":row.world_rect,"image_sha256":row.image_sha256})
	var final_path:=BOOK.ROOT+"/"+key+"/view.png"
	frames.append({"file":"view.png","world_rect":final_rect,"image_sha256":FileAccess.get_sha256(final_path)})
	var volume:=BOOK.read_volume(key)
	if not BOOK.write_view_geometry(key,{"version":1,"journey":volume.journey,"frames":frames}):
		push_warning("Spatial view metadata was not sealed; photographs remain available as legacy views")

func panorama_ground(p:Vector2)->Vector2:
	return Vector2(-5120,-1440)+p*Vector2(10240./1536.,2880./512.)

func panorama_wall(points:Array, perimeter:bool=false)->void:
	var body:=StaticBody2D.new()
	var shape:=CollisionPolygon2D.new()
	var corners:=PackedVector2Array()
	for point:Vector2 in points:corners.append(panorama_ground(point))
	if perimeter:shape.build_mode=CollisionPolygon2D.BUILD_SEGMENTS
	shape.polygon=corners
	body.add_child(shape)
	add_child(body)

func install_panorama_obstacles()->void:
	panorama_banks_active=true
	for old in find_children("*","StaticBody2D",true,false):player.add_collision_exception_with(old)
	panorama_wall([Vector2(2,2),Vector2(1534,2),Vector2(1534,510),Vector2(2,510)],true)
	# Two bank-to-bank silhouettes leave the painted bridge deck open.
	panorama_wall([Vector2(968,239),Vector2(919,258),Vector2(851,276),Vector2(800,291),Vector2(791,317),Vector2(828,350),Vector2(856,372),Vector2(896,379),Vector2(918,362),Vector2(873,342),Vector2(851,316),Vector2(858,290),Vector2(936,263)])
	panorama_wall([Vector2(852,392),Vector2(901,399),Vector2(861,425),Vector2(808,446),Vector2(783,458),Vector2(775,477),Vector2(843,500),Vector2(865,512),Vector2(565,512),Vector2(603,488),Vector2(676,469),Vector2(704,444),Vector2(761,424),Vector2(812,416)])
	for base:Vector2 in [Vector2(91,94),Vector2(307,142),Vector2(477,76),Vector2(681,209),Vector2(965,136),Vector2(1340,155),Vector2(300,374),Vector2(548,430),Vector2(695,374)]:
		var width:=24. if base.x==1340 else 8.
		panorama_wall([base+Vector2(-width,-5),base+Vector2(0,-9),base+Vector2(width,-4),base+Vector2(width*.7,4),base+Vector2(-width*.8,4)])