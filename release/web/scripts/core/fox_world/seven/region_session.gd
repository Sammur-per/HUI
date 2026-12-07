extends B2ExplorationSession
## Keep new entity events outside the immutable creek v3 snapshot.
var local_region:="den"
var region_events:Array=[]
var fresh:Dictionary={}
var levels:Dictionary={}

func snapshot_region()->String:return local_region

func note(id:String,channel:String,detail:String)->bool:
	var token:=id+"|"+channel+"|"+detail
	if fresh.has(token):return false
	fresh[token]=true
	levels[id+"|"+channel]=true
	region_events.append({"id":id,"channel":channel,"detail":detail,"seconds":elapsed_world_seconds()})
	revision+=1
	discovery.emit(channel,id)
	return true

func reload_events(rows:Array)->void:
	region_events=rows.duplicate(true)
	fresh.clear()
	levels.clear()
	for row in rows:
		fresh[row.id+"|"+row.channel+"|"+row.detail]=true
		levels[row.id+"|"+row.channel]=true

func mark_perceived(id:String,sense:String)->bool:
	if id.begins_with("habitat."):return note(id,"perception",sense)
	return super.mark_perceived(id,sense)

func is_perceived(id:String)->bool:
	return levels.has(id+"|perception") or super.is_perceived(id)

func mark_contact(id:String,action:String)->bool:
	if id.begins_with("habitat."):return note(id,"contact",action)
	return super.mark_contact(id,action)

func has_contact(id:String,action:String="")->bool:
	if id.begins_with("habitat."):
		return levels.has(id+"|contact") if action=="" else fresh.has(id+"|contact|"+action)
	return super.has_contact(id,action)

func note_witnessed_once(id:String,description:String)->void:
	if id.begins_with("habitat."):note(id,"witness",description)
	else:super.note_witnessed_once(id,description)

func heard_source(entity:String,source:String)->bool:
	if entity.begins_with("voice."):return fresh.has(entity+"|hearing|"+source)
	return super.heard_source(entity,source)

func hear_source_once(entity:String,source:String)->bool:
	if not entity.begins_with("voice."):return super.hear_source_once(entity,source)
	if source.get_slice(".",0)!=local_region:return false
	return heard_source(entity,source) or note(entity,"hearing",source)
const TREE_UNIT = preload("res://data/zhiwei/tree_water.json")

func tree_unit_available()->bool:
	return TREE_UNIT.data.review_status=="human_verified"

func tree_observations()->Array:
	var found:Array=[]
	for row:Dictionary in region_events:
		if row.id==TREE_UNIT.data.entity_id and row.channel=="witness" and row.detail.begins_with("tree.water_path.v1/"):
			found.append(row)
	return found

func observe_structure(part:String)->bool:
	var unit:Dictionary=TREE_UNIT.data
	if not tree_unit_available() or not has_contact(unit.entity_id,"observe"):return false
	var allowed:Array=unit.completion.observe.duplicate()
	allowed.append("bark")
	allowed.append(unit.completion.watch)
	if part not in allowed:return false
	return note(unit.entity_id,"witness","tree.water_path.v1/"+part)

const FIELD_NOTES=preload("res://data/zhiwei/regional_notes.json")
var native_notes:Dictionary={}

func restore(saved:Variant)->bool:
	if not super.restore(saved):return false
	native_notes.clear()
	for row:Dictionary in saved.experience_records:
		if row.kind=="observed":native_notes[row.entity_instance_id+"|"+row.description]=true
	return true

func record_note(key:String)->bool:
	var row:Dictionary=FIELD_NOTES.data.get(key,{})
	if row.get("archived",false) or row.get("review_status")!="human_verified":return false
	var id:String=row.entity_id
	var detail:=key+".v1/detail"
	if not has_contact(id,"touch_water" if key=="water.oxygen" else "observe") or has_knowledge(id):return false
	if id.begins_with("habitat."):return note(id,"witness",detail)
	var previous:=revision
	note_witnessed_once(id,detail)
	if revision==previous:return false
	native_notes[id+"|"+detail]=true
	return true

func has_knowledge(entity_id:String)->bool:
	if entity_id!=TREE_UNIT.data.entity_id:
		for key:String in preload("res://data/zhiwei/regional_notes.json").data:
			var row:Dictionary=preload("res://data/zhiwei/regional_notes.json").data[key]
			if row.entity_id==entity_id and row.review_status=="human_verified":
				return has_contact(entity_id,"touch_water" if key=="water.oxygen" else "observe") and (fresh.has(entity_id+"|witness|"+key+".v1/detail") or native_notes.has(entity_id+"|"+key+".v1/detail"))
		return super.has_knowledge(entity_id)
	if not tree_unit_available() or not has_contact(entity_id,"observe"):return false
	var required:Array=TREE_UNIT.data.completion.observe.duplicate()
	required.append(TREE_UNIT.data.completion.watch)
	for part:String in required:
		if not fresh.has(entity_id+"|witness|tree.water_path.v1/"+part):return false
	return true
