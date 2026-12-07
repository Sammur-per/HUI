class_name B2ExplorationContracts
extends RArtSampleContracts
var knowledge_entries:Dictionary={}
var layout_sha:=""
func _init()->void:
	super()
	schemas.session=read_json("res://data/fox_world_m5/b2r1/session.schema.json")
	schemas.save=read_json("res://data/fox_world_m5/b2r1/save.schema.json")
	layout_sha=FileAccess.get_file_as_string("res://data/fox_world_m5/b1r/layout.json").replace("\r\n","\n").sha256_text()
func detached_copy()->FoxWorldContracts:
	var copy:=B2ExplorationContracts.new()
	copy.documents=documents.duplicate(true);copy.schemas=schemas.duplicate(true)
	copy.sample_scope=sample_scope.duplicate(true);copy.knowledge_entries=knowledge_entries.duplicate(true)
	return copy
func verified_pair(entity_id:String,knowledge_id:String)->Dictionary:
	if entity(entity_id).is_empty():return {}
	# v3 proofs require a matching v3 observation. Regional v4 contacts live separately.
	if entity(entity_id).is_empty():return {}
	var row:Dictionary=knowledge_entries.get(knowledge_id,{})
	if row.get("verified",false)!=true or row.get("review_status")!="human_verified" or row.get("source","").is_empty() or row.get("review_evidence","").is_empty() or entity_id not in row.get("entity_ids",[]):return {}
	return row
func validate_session(value:Variant)->Array[String]:
	var errors:=super.validate_session(value)
	if not errors.is_empty():return errors
	if value.layout_sha256!=layout_sha:errors.append("session: layout version mismatch")
	# Old color_stages and old discovered_knowledge stay reserved; no single global colour progress.
	if not value.exploration_state.color_stages.is_empty() or not value.discovered_knowledge.is_empty():errors.append("session: legacy colour/knowledge fields reserved")
	var keys:Dictionary={}
	for row:Dictionary in value.path_cells:
		var token:="%s:%d:%d"%[row.region_id,row.x,row.y]
		if keys.has(token) or row.position[1]>=1440 or int(row.position[0]/16)!=int(row.x) or int(row.position[1]/16)!=int(row.y):errors.append("session: invalid/duplicate path cell")
		keys[token]=true
	keys={}
	for row:Dictionary in value.contact_states:
		if entity(row.entity_instance_id).is_empty() or keys.has(row.entity_instance_id) or not _unique(row.actions):errors.append("session: invalid contact")
		keys[row.entity_instance_id]=true
	if keys.size()!=value.observed_entities.size() or not value.observed_entities.all(func(id:String)->bool:return keys.has(id)):
		errors.append("session: contact/observation references differ")
	keys={}
	for row:Dictionary in value.knowledge_records:
		var token:String=row.entity_instance_id+":"+row.knowledge_id
		var approved:=verified_pair(row.entity_instance_id,row.knowledge_id)
		var observed:=false
		for contact:Dictionary in value.contact_states:
			if contact.entity_instance_id==row.entity_instance_id and "observe" in contact.actions:observed=true
		if not observed:errors.append("session: knowledge requires observed object")
		if keys.has(token) or approved.is_empty() or approved.get("source")!=row.source or approved.get("review_evidence")!=row.review_evidence:errors.append("session: knowledge not verified")
		keys[token]=true
	return errors
