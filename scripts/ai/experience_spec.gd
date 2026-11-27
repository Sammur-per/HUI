class_name HUIExperienceSpec
extends RefCounted
const SCHEMA_PATH := "res://data/world_engine/experience_schema.json"
const BEHAVIORS := {"mother":["watch","rest"],"squirrel":["dig","listen"],"berry":["rest"]}

static func validate(value: Variant,spec: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCHEMA_PATH))
	WorldSpec._shape(value,schema,"event",errors)
	if not errors.is_empty():return {"ok":false,"errors":errors}
	var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/experience_registry.json"))
	var beat: Dictionary = registry.beats[value.beat]
	if value.title != beat.title or value.message != beat.message:errors.append("Ungrounded narrative")
	for choice in value.choices:
		var known: Dictionary = registry.choices[choice.id]
		if choice.label != known.label or choice.energy_delta != known.energy_delta:errors.append("Unexecutable choice")
	var entity: Dictionary = {}
	for item in spec.entities:
		if item.id == value.npc.entity:entity = item
	if entity.is_empty() or value.npc.behavior not in BEHAVIORS.get(entity.get("type",""),[]):errors.append("Unknown NPC behavior")
	if not entity.is_empty() and (beat.npc_type not in ["any",entity.type] or beat.behavior not in ["any",value.npc.behavior] or value.environment.weather != beat.weather):errors.append("Narrative/state mismatch")
	if value.choices[0].id == value.choices[1].id:errors.append("Duplicate choices")
	return {"ok":errors.is_empty(),"errors":errors,"event":WorldSpec.canonical(value,schema) if errors.is_empty() else {}}
