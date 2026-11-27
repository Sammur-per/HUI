class_name WorldSpec
extends RefCounted
const SCHEMA_PATH := "res://data/world_engine/schema.json"
const CONTRACT_PATH := "res://data/world_engine/contract.json"

static func _shape(value: Variant,schema: Dictionary,at: String,errors: Array[String]) -> void:
	if errors.size()>12:return
	if schema.has("const") and value!=schema["const"]:errors.append(at+": constant mismatch");return
	if schema.has("enum"):
		var allowed := false
		for option in schema["enum"]:
			if value == option:allowed = true;break
		if not allowed:errors.append(at+": unsupported value");return
	match String(schema.get("type","")):
		"object":
			if not value is Dictionary:errors.append(at+": expected object");return
			for key in schema.get("required",[]):
				if not value.has(key):errors.append(at+": missing "+key)
			var properties: Dictionary=schema.get("properties",{})
			for key in value:
				if schema.get("additionalProperties",true)==false and not properties.has(key):errors.append(at+": unknown field "+str(key))
				elif properties.has(key):_shape(value[key],properties[key],at+"."+str(key),errors)
		"array":
			if not value is Array:errors.append(at+": expected array");return
			if value.size()<int(schema.get("minItems",0)) or value.size()>int(schema.get("maxItems",100)):errors.append(at+": array bound");return
			for i in value.size():_shape(value[i],schema.get("items",{}),at+"[%d]"%i,errors)
		"string":
			if not value is String:errors.append(at+": expected text");return
			if value.strip_edges().length()<int(schema.get("minLength",0)) or value.length()>int(schema.get("maxLength",500)):errors.append(at+": text bound")
			if schema.has("pattern") and RegEx.create_from_string(schema.pattern).search(value)==null:errors.append(at+": invalid id")
		"integer","number":
			if not (value is int or value is float):errors.append(at+": expected number");return
			var n:=float(value)
			if not is_finite(n) or n<float(schema.get("minimum",-INF)) or n>float(schema.get("maximum",INF)) or (schema.type=="integer" and n!=floorf(n)):errors.append(at+": numeric bound")

static func validate(value: Variant) -> Dictionary:
	var errors: Array[String]=[]
	var schema: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SCHEMA_PATH))
	_shape(value,schema,"world",errors)
	if not errors.is_empty():return {"ok":false,"errors":errors}
	var spec: Dictionary=value
	var contract: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CONTRACT_PATH))
	var template: Dictionary=contract.templates[spec.template]
	if spec.category!=template.category or spec.mode!=template.mode:errors.append("Identity/control mode unsupported")
	var regions: Dictionary={}
	var home: Array[String]=[]
	for region in spec.regions:
		if regions.has(region.id) or not template.anchors.has(region.anchor):errors.append("Invalid region/anchor")
		regions[region.id]=region
		if region.anchor=="home":home.append(region.id)
	if home.size()!=1:errors.append("Missing unique home")
	for region in spec.regions:
		for link in region.links:
			if not regions.has(link) or region.id not in regions[link].links:errors.append("Invalid region connection")
	var visited: Dictionary={}
	var pending: Array=home.duplicate()
	while not pending.is_empty():
		var id: String=pending.pop_back()
		if visited.has(id) or not regions.has(id):continue
		visited[id]=true
		pending.append_array(regions[id].links)
	if visited.size()!=regions.size():errors.append("Unreachable region")
	var entities: Dictionary={}
	var occupied: Dictionary={}
	for entity in spec.entities:
		if entities.has(entity.id) or not regions.has(entity.region):errors.append("Invalid entity");continue
		var anchor: String=regions[entity.region].anchor
		if occupied.has(anchor):errors.append("Entity anchor overlap")
		occupied[anchor]=true
		entities[entity.id]=entity
	var rules: Dictionary={}
	var food:=int(spec.resources.food)
	for rule in spec.rules:
		var key: String=rule.target+":"+rule.action
		if not entities.has(rule.target) or rule.action not in entities[rule.target].actions or rules.has(key):errors.append("Invalid rule")
		rules[key]=rule
		food+=maxi(0,int(rule.food_delta))*int(rule.max_uses)
	var goals: Dictionary={}
	var uses: Dictionary={}
	var required_food:=0
	var energy:=0.0
	for goal in spec.objectives:
		var key: String=goal.target+":"+goal.action
		if goals.has(goal.id) or not rules.has(key):errors.append("Unexecutable objective");continue
		goals[goal.id]=true
		uses[key]=int(uses.get(key,0))+int(goal.count)
		if uses[key]>rules[key].max_uses:errors.append("Insufficient interactions")
		required_food+=maxi(0,-int(rules[key].food_delta))*int(goal.count)
		energy+=maxf(0,-float(rules[key].energy_delta))*int(goal.count)
	if required_food>food or energy>float(spec.resources.energy):errors.append("Insufficient resources")
	if not entities.has(spec["return"].entity) or entities[spec["return"].entity].type!="mother":errors.append("Missing return target")
	if spec["return"].requires.size()!=goals.size():errors.append("Invalid return conditions")
	for id in spec["return"].requires:
		if not goals.has(id):errors.append("Invalid return objective")
	for fact in spec.knowledge:
		if fact.fact_id not in contract.fact_ids or not entities.has(fact.target):errors.append("Unknown knowledge reference")
	if spec.has("provenance") and spec.provenance.get("source","") not in ["ai","offline_example"]:errors.append("Invalid generation source")
	return {"ok":errors.is_empty(),"errors":errors,"spec":canonical(spec,schema) if errors.is_empty() else {}}

static func contract() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CONTRACT_PATH))

# Godot's JSON reader returns floats. Convert only fields already validated as integers.
static func canonical(value: Variant,schema: Dictionary) -> Variant:
	if schema.get("type","") == "integer":return int(value)
	if value is Dictionary:
		var output: Dictionary = value.duplicate(true)
		for key in output:
			if schema.get("properties",{}).has(key):output[key] = canonical(output[key],schema.properties[key])
		return output
	if value is Array:
		var output: Array = []
		for item in value:output.append(canonical(item,schema.get("items",{})))
		return output
	return value
