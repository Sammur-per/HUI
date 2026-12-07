extends "res://scripts/ui/fox_world/r2b/forest.gd"

# Ground-plane inspection sites, relative to the existing ancient tree's foot.
const SITES := {"trunk":Vector2(0,10), "west_root":Vector2(-53,8), "east_root":Vector2(56,11)}
const SITE_NAMES := {"trunk":"树干","west_root":"西侧树根","east_root":"东侧树根"}
# Sniff radius, brush radius, peak rotation (radians), spring duration.
const FLORA := {
	"hui.m4b.x01.fern.v1":[42.,22.,.15,.76],
	"hui.m4b.x01.grass.v1":[27.,15.,.21,.48],
	"hui.m4b.x01.white_flowers.v1":[34.,12.,.09,.88],
	"hui.m4b.x01.purple_flowers.v1":[32.,12.,.085,.82]}
var plants:Dictionary={}
var springs:Dictionary={}
var resting_angles:Dictionary={}
var previous_foot:Vector2
var inspection:Dictionary={}

func _ready()->void:
	await super._ready()
	if not resident_ready:return
	for id:String in descriptors:
		var asset:String=descriptors[id].asset_id
		if FLORA.has(asset):
			plants[id]=FLORA[asset]
			resting_angles[id]=sprites[id].rotation
	previous_foot=player.position

func ancient_target(id:String)->bool:return id==ANCIENT

func nearest_site(id:String=ANCIENT)->String:
	var local:Vector2=player.position-descriptors[id].position
	var best:="trunk"
	for site:String in SITES:
		if local.distance_squared_to(SITES[site])<local.distance_squared_to(SITES[best]):best=site
	return best

func rejection(id:String, site:String, verb:String)->String:
	if paused_world or knowledge_open or _closing:return "world_paused"
	if focused_id!=id:return "focus_changed"
	var point:Vector2=descriptors[id].position
	var radius:=float(_tuning.observe_distance_px)
	if ancient_target(id):
		point+=Vector2(SITES[site])
		if verb=="sniff":radius=51.
	elif verb=="sniff":radius=plants[id][0]
	if player.position.distance_to(point)>radius or not _line_clear(player.position,point,id):return "out_of_range_or_occluded"
	if Input.get_vector("ui_left","ui_right","ui_up","ui_down").length_squared()>.001 or actual_speed>1. or stationary_seconds<float(_tuning.dwell_seconds):return "pause_to_observe"
	return ""

func perform_action(verb:String)->Dictionary:
	var id:=focused_id
	if not resident_ready or verb not in ["observe","sniff"] or (not ancient_target(id) and not plants.has(id)):
		if verb in ["observe","sniff","listen","touch_water","knowledge","exit"]:
			cancel_inspection()
		return super.perform_action(verb)
	if not inspection.is_empty():return {"ok":false,"reason":"interaction_in_progress"}
	var site:=nearest_site(id) if ancient_target(id) else ""
	var reason:=rejection(id,site,verb)
	if reason!="":
		message="稍作停留，再观察或嗅闻" if reason=="pause_to_observe" else "需要更近一些，或换一个无遮挡的位置"
		return {"ok":false,"reason":reason}
	_focus_locked=true
	var point:Vector2=descriptors[id].position
	if ancient_target(id):point+=Vector2(SITES[site])
	if absf(point.x-player.position.x)>1.:player.direction=signf(point.x-player.position.x)
	var pose:=verb
	if verb=="observe" and ancient_target(id):pose="listen" if site=="trunk" else "interact"
	player.respond(pose)
	inspection={"id":id,"site":site,"verb":verb,"remaining":.72 if verb=="observe" else .94}
	message=(SITE_NAMES[site] if ancient_target(id) else target_name(id))+(" · 观察" if verb=="observe" else " · 嗅闻")
	return {"ok":true,"pending":true,"site":site}

func cancel_inspection()->void:
	if inspection.is_empty():return
	player.action_left=0.
	inspection.clear()

func set_paused(value:bool)->void:
	if value:cancel_inspection()
	super.set_paused(value)
	if play_ready and is_instance_valid(overlay):
		# TouchAction paints its own labels. Refresh after focus/pause transitions.
		overlay._process(.1)
		for button:TouchAction in overlay.buttons.values():button.queue_redraw()

func _physics_process(delta:float)->void:
	super._physics_process(delta)
	if not resident_ready:return
	if paused_world or knowledge_open or _closing:
		cancel_inspection()
		previous_foot=player.position
		return
	update_plants(delta)
	if inspection.is_empty():return
	var id:String=inspection.id
	var site:String=inspection.site
	var verb:String=inspection.verb
	if rejection(id,site,verb)!="":
		cancel_inspection()
		return
	inspection.remaining-=delta
	if inspection.remaining>0.:return
	inspection.clear()
	exploration.mark_contact(id,verb)
	if ancient_target(id):
		exploration.note_witnessed_once(id,("观察" if verb=="observe" else "嗅闻")+str(SITE_NAMES[site]))
	elif verb=="sniff":
		bend(id,-player.direction,.45)
	if verb=="sniff":mode="scent"
	_update_visuals()

func bend(id:String,side:float,strength:float)->void:
	springs[id]={"age":0.,"side":side,"strength":strength}

func update_plants(delta:float)->void:
	var step_vector:Vector2=player.position-previous_foot
	if step_vector.length_squared()>.01 and step_vector.length()<48.:
		for id:String in plants:
			var point:Vector2=descriptors[id].position
			var radius:float=plants[id][1]
			if previous_foot.distance_squared_to(point)<=radius*radius:continue
			var closest:=Geometry2D.get_closest_point_to_segment(point,previous_foot,player.position)
			if closest.distance_squared_to(point)<=radius*radius:
				var side:=signf(step_vector.x) if absf(step_vector.x)>.1 else signf(point.x-player.position.x)
				bend(id,side if side!=0 else 1.,1.)
	previous_foot=player.position
	for id:String in springs.keys():
		var pulse:Dictionary=springs[id]
		pulse.age+=delta
		var t:=minf(1.,pulse.age/float(plants[id][3]))
		sprites[id].rotation=resting_angles[id]+float(plants[id][2])*pulse.side*pulse.strength*sin(TAU*t)*pow(1.-t,1.4)
		if t>=1.:springs.erase(id)
