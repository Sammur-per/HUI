class_name B2ExplorationSession
extends FoxWorldSession
signal discovery(channel:String,entity_id:String)
signal path_added(cell:Dictionary)
var _paths:Dictionary={}
var _perceived:Dictionary={}
var _sound_witnesses:Dictionary={}
var _contacts:Dictionary={}
var _known:Dictionary={}
var revision:=0
var _previous:=Vector2.ZERO
var _has_previous:=false
var _residual:=0.0
var rejected_segments:=0
var merged_samples:=0
func reset(seed_value:int)->bool:
	var legacy:=RArtSampleContracts.new()
	legacy.documents=contracts.documents.duplicate(true)
	var candidate:=FoxWorldSession.new(legacy).snapshot()
	candidate.schema_version=3
	candidate.world_version="fox-b2r1-v1";candidate.asset_version="m4b-029b3fd"
	candidate.layout_sha256=contracts.layout_sha
	candidate.path_cells=[];candidate.contact_states=[];candidate.knowledge_records=[]
	for item:Dictionary in contracts.documents.world.entities:
		if item.entity_instance_id=="creek.b1_fox_01":candidate.fox_position=item.position.duplicate()
	return restore(candidate)
func restore(value:Variant)->bool:
	if not super.restore(value):return false
	_paths={};_perceived={};_contacts={};_known={}
	for row:Dictionary in _state.path_cells:_paths["%s:%d:%d"%[row.region_id,row.x,row.y]]=true
	for row:Dictionary in _state.perception_progress:_perceived[row.entity_instance_id+":"+row.mode]=true
	for row:Dictionary in _state.contact_states:_contacts[row.entity_instance_id]=row.actions
	for row:Dictionary in _state.knowledge_records:_known[row.entity_instance_id+":"+row.knowledge_id]=true
	_sound_witnesses.clear()
	for row:Dictionary in _state.experience_records:
		if row.kind=="observed" and row.description.begins_with("听辨声源 "):
			_sound_witnesses[str(row.entity_instance_id)+":"+row.description.trim_prefix("听辨声源 ")]=true
	_has_previous=false;_residual=0;revision=0
	return true
func update_fox(region_id:String,point:Vector2,facing:Vector2)->bool:
	if region_id!="creek" or not contracts.region_rect(region_id).has_point(point) or absf(facing.x)+absf(facing.y)!=1 or facing.x*facing.y!=0:return false
	_state.region_id=region_id;_state.fox_position=[point.x,point.y];_state.fox_direction=[facing.x,facing.y]
	return true # O(1) hot path: do not copy/validate thousands of cells every quarter second.
func sample_path(point:Vector2,moving:bool,clear_segment:Callable)->int:
	if not _has_previous:_previous=point;_has_previous=true;return 0
	var from:=_previous;_previous=point
	var delta:=point-from;var length:=delta.length()
	if length>48:_residual=0;rejected_segments+=1;return 0
	if not moving or length<.001:return 0
	if not clear_segment.call(from,point):_residual=0;rejected_segments+=1;return 0
	var count:=0;var cursor:=18.0-_residual
	while cursor<=length:
		var p:=from+delta*(cursor/length)
		if p.x>=0 and p.x<2560 and p.y>=0 and p.y<1440:
			var x:=int(p.x/16);var y:=int(p.y/16);var token:="creek:%d:%d"%[x,y]
			if not _paths.has(token):
				var row:Dictionary={"region_id":"creek","x":x,"y":y,"position":[p.x,p.y]}
				_state.path_cells.append(row);_paths[token]=true;revision+=1;count+=1;path_added.emit(row)
			else:merged_samples+=1
		cursor+=18
	_residual=fmod(_residual+length,18.0)
	return count
func _record(kind:String,entity_id:String)->void:
	if _state.experience_records.size()<2048:
		_state.experience_records.append({"record_id":"e%06d"%(_state.experience_records.size()+1),"kind":kind,"world_seconds":_state.world_time.elapsed_seconds,"region_id":"creek","entity_instance_id":entity_id,"knowledge_id":null,"description":"local exploration: "+kind})
func mark_perceived(entity_id:String,mode:String)->bool:
	if contracts.entity(entity_id).is_empty() or mode not in ["hearing","scent"]:return false
	var token:=entity_id+":"+mode
	if _perceived.has(token):return false
	_perceived[token]=true;_state.perception_progress.append({"entity_instance_id":entity_id,"mode":mode,"stage":1})
	_record("perceived",entity_id);revision+=1;discovery.emit("perception",entity_id);return true
func heard_source(entity:String,source:String)->bool:
	return _sound_witnesses.has(entity+":"+source) and _perceived.has(entity+":hearing")

func hear_source_once(entity:String,source:String)->bool:
	if heard_source(entity,source):return true
	var token:=entity+":hearing"
	var key:=entity+":"+source
	var perceive:=not _perceived.has(token)
	var witness:=not _sound_witnesses.has(key)
	if _state.experience_records.size()+int(perceive)+int(witness)>2048:return false
	if perceive and _state.perception_progress.size()>=256:return false
	if contracts.entity(entity).is_empty():return false
	# Commit the complete pair before observers can snapshot or react to discovery.
	if perceive:
		_perceived[token]=true
		_state.perception_progress.append({"entity_instance_id":entity,"mode":"hearing","stage":1})
		_record("perceived",entity)
	if witness:
		_record("observed",entity)
		_state.experience_records.back().description="听辨声源 "+source
		_sound_witnesses[key]=true
	revision+=1
	if perceive:discovery.emit("perception",entity)
	return true

func is_perceived(entity_id:String)->bool:return _perceived.has(entity_id+":hearing") or _perceived.has(entity_id+":scent")
func mark_contact(entity_id:String,action:String)->bool:
	if contracts.entity(entity_id).is_empty() or action not in ["observe","approach","sniff","listen","touch_water"]:return false
	if not _contacts.has(entity_id):
		var actions:Array=[];_contacts[entity_id]=actions
		_state.contact_states.append({"entity_instance_id":entity_id,"actions":actions})
	if action in _contacts[entity_id]:return false
	_contacts[entity_id].append(action)
	if entity_id not in _state.observed_entities:_state.observed_entities.append(entity_id)
	_record("observed",entity_id);revision+=1;discovery.emit("contact",entity_id);return true
func has_contact(entity_id:String,action:String="")->bool:return _contacts.has(entity_id) and (action.is_empty() or action in _contacts[entity_id])
func record_knowledge(entity_id:String,knowledge_id:String)->bool:
	var approved:Dictionary=contracts.verified_pair(entity_id,knowledge_id)
	if approved.is_empty() or not has_contact(entity_id,"observe"):return false
	var token:=entity_id+":"+knowledge_id
	if _known.has(token):return false
	_known[token]=true
	_state.knowledge_records.append({"entity_instance_id":entity_id,"knowledge_id":knowledge_id,"source":approved.source,"review_evidence":approved.review_evidence})
	revision+=1;discovery.emit("knowledge",entity_id);return true
func has_knowledge(entity_id:String)->bool:
	for token:String in _known:
		if token.begins_with(entity_id+":"):return true
	return false
func tick_time(seconds:float)->void:_state.world_time.elapsed_seconds+=maxf(0,seconds)
func path_cells()->Array:return _state.path_cells.duplicate(true)

func snapshot_region()->String:return _state.region_id

func stats()->Dictionary:
	return {"paths":_paths.size(),"perception":_perceived.size(),"contacts":_contacts.size(),"knowledge":_known.size(),"revision":revision}

func get_session_id()->String:return _state.session_id

func update_animal(id:String, profile_id:String, phase:String, point:Vector2, seconds:float) -> void:
	var row:={"entity_instance_id":id,"behavior_profile_id":profile_id,"state":phase,"position":[point.x,point.y],"elapsed_seconds":seconds}
	for index in _state.animal_states.size():
		if _state.animal_states[index].entity_instance_id==id:
			_state.animal_states[index]=row
			revision+=1
			return
	_state.animal_states.append(row)
	revision+=1

func elapsed_world_seconds() -> float:
	return _state.world_time.elapsed_seconds

func note_witnessed_once(id:String, description:String) -> void:
	if contracts.entity(id).is_empty() or _state.experience_records.size()>=2048:return
	for row:Dictionary in _state.experience_records:
		if row.entity_instance_id==id and row.kind=="observed" and row.description==description:return
	_record("observed",id)
	_state.experience_records.back().description=description
	revision+=1
