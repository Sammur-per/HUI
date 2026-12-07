class_name B2InteractionSystem
extends RefCounted
var session:B2ExplorationSession
var entities:Dictionary={}
var clear_line:Callable
var active_perception:Dictionary={}
var _near_time:Dictionary={}
var tuning:Dictionary={}
func configure(owner_session:B2ExplorationSession,descriptors:Dictionary,line_test:Callable)->void:
	session=owner_session;entities=descriptors;clear_line=line_test
	tuning=FoxWorldContracts.read_json("res://data/fox_world_m5/b2r1/tuning.json")
func eligible(entity_id:String,point:Vector2,limit:float)->bool:
	if not entities.has(entity_id):return false
	var entity:Dictionary=entities[entity_id]
	return entity.get("enabled",true) and entity.region_id==session.snapshot_region() and point.distance_to(entity.position)<=limit and clear_line.call(point,entity.position,entity_id)
func scan(point:Vector2,active:bool,mode:String,delta:float,approach_allowed:bool=false)->void:
	active_perception={}
	for entity_id:String in entities:
		var e:Dictionary=entities[entity_id]
		if active and mode in e.senses and eligible(entity_id,point,float(tuning.sense_radius_px)):
			active_perception[entity_id]=true;session.mark_perceived(entity_id,mode)
		if approach_allowed and "approach" in e.actions and eligible(entity_id,point,float(tuning.approach_distance_px)):
			_near_time[entity_id]=float(_near_time.get(entity_id,0))+delta
			if _near_time[entity_id]>=.45:session.mark_contact(entity_id,"approach")
		else:_near_time.erase(entity_id)
func attempt(entity_id:String,action:String,point:Vector2,speed:float,stationary_seconds:float)->Dictionary:
	if not entities.has(entity_id):return {"ok":false,"reason":"unknown_entity"}
	var entity:Dictionary=entities[entity_id]
	if action not in entity.actions:return {"ok":false,"reason":"unsupported_action"}
	var limits:Dictionary={"observe":tuning.observe_distance_px,"approach":tuning.approach_distance_px,"sniff":tuning.sniff_distance_px,"listen":tuning.listen_distance_px,"touch_water":tuning.touch_water_distance_px}
	if not eligible(entity_id,point,float(limits.get(action,0))):return {"ok":false,"reason":"out_of_range_or_occluded"}
	if action!="approach" and (speed>float(tuning.stationary_speed_px) or stationary_seconds<float(tuning.dwell_seconds)):return {"ok":false,"reason":"pause_to_observe"}
	var fresh:=session.mark_contact(entity_id,action)
	return {"ok":true,"new_event":fresh,"entity_id":entity_id,"action":action}
