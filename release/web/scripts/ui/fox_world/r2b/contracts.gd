extends B2ExplorationContracts
const ID := "creek.squirrel_probe"
const PROFILE := "squirrel_basic"
const HOME := Vector2(1110,1000)
const RANGE := 205.
const STATES := ["idle","forage","alert","observe","flee","recover","rest"]
var resident: Dictionary
var ecology: Dictionary

func _init() -> void:
	super()
	# The optional resident is present only in this forest. Reuse its registered identity.
	resident=super.entity(ID)
	ecology=super.behavior(PROFILE)
	resident.position=[HOME.x,HOME.y]
	ecology.states=STATES.duplicate()
	layout_sha=(layout_sha+"|r2b-squirrel-v1|1110,1000").sha256_text()

func entity(id:String) -> Dictionary:
	if id==ID:return resident.duplicate(true)
	return super.entity(id)

func behavior(id:String) -> Dictionary:
	if id==PROFILE:return ecology.duplicate(true)
	return super.behavior(id)

func validate_session(value:Variant) -> Array[String]:
	var errors:=super.validate_session(value)
	if not errors.is_empty():return errors
	for row:Dictionary in value.animal_states:
		if row.entity_instance_id==ID and Vector2(row.position[0],row.position[1]).distance_to(HOME)>RANGE+.1:
			errors.append("squirrel outside home range")
	return errors

func detached_copy() -> FoxWorldContracts:
	var copy=get_script().new()
	copy.documents=documents.duplicate(true)
	copy.schemas=schemas.duplicate(true)
	copy.knowledge_entries=knowledge_entries.duplicate(true)
	copy.sample_scope=sample_scope.duplicate(true)
	return copy
