class_name FoxWorldContracts
extends RefCounted
## The same versioned JSON schemas validate fixtures, runtime data and save state.
const DATA_ROOT := "res://data/fox_world_m5/"
const DOCUMENTS := ["world", "regions", "asset_usage", "behaviors", "audio"]
const REGION_IDS := ["den", "trail", "flower_glade", "bird_wood", "ancient_grove", "creek", "rock_slope"]
const SCHEMA_KEYS := ["$schema", "title", "type", "required", "properties", "additionalProperties", "items", "enum", "pattern", "minItems", "maxItems", "minimum", "maximum"]
var documents: Dictionary = {}
var schemas: Dictionary = {}

func _init(load_defaults := true) -> void:
	if not load_defaults:
		return
	for name: String in DOCUMENTS:
		documents[name] = read_json(DATA_ROOT + name + ".json")
	for name: String in DOCUMENTS + ["session", "save"]:
		schemas[name] = read_json(DATA_ROOT + name + ".schema.json")

func detached_copy() -> FoxWorldContracts:
	var copy := FoxWorldContracts.new(false)
	copy.documents = documents.duplicate(true)
	copy.schemas = schemas.duplicate(true)
	return copy

static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

static func _matches(value: Variant, kind: String) -> bool:
	match kind:
		"object": return value is Dictionary
		"array": return value is Array
		"string": return value is String
		"boolean": return value is bool
		"null": return value == null
		"number": return (value is int or value is float) and is_finite(float(value))
		"integer": return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))
	return false

static func schema_errors(value: Variant, schema: Dictionary, at := "$") -> Array[String]:
	var errors: Array[String] = []
	if schema.is_empty():
		return [at + ": missing schema"]
	for key in schema:
		if key not in SCHEMA_KEYS:
			return [at + ": unsupported schema keyword " + str(key)]
	var types: Array = schema.get("type", []) if schema.get("type") is Array else [schema.get("type", "")]
	var matches := false
	for kind in types:
		if _matches(value, kind):
			matches = true
	if not matches:
		return [at + ": type mismatch"]
	if schema.has("enum"):
		var enum_matches := false
		for option in schema.enum:
			if (value is int or value is float) and (option is int or option is float):
				enum_matches = enum_matches or float(value) == float(option)
			elif typeof(value) == typeof(option):
				enum_matches = enum_matches or value == option
		if not enum_matches:
			errors.append(at + ": enum mismatch")
	if value is int or value is float:
		if float(value) < float(schema.get("minimum", -INF)) or float(value) > float(schema.get("maximum", INF)):
			errors.append(at + ": out of range")
	if value is String and schema.has("pattern"):
		var regex := RegEx.create_from_string(schema.pattern)
		if regex.search(value) == null:
			errors.append(at + ": pattern mismatch")
	if value is Dictionary:
		for key in schema.get("required", []):
			if not value.has(key):
				errors.append(at + ": missing " + str(key))
		var properties: Dictionary = schema.get("properties", {})
		for key in value:
			if properties.has(key):
				errors.append_array(schema_errors(value[key], properties[key], at + "." + str(key)))
			elif schema.get("additionalProperties", true) == false:
				errors.append(at + ": unknown field " + str(key))
	if value is Array:
		if value.size() < int(schema.get("minItems", 0)) or value.size() > int(schema.get("maxItems", 1000000)):
			return [at + ": array size"]
		for i in value.size():
			errors.append_array(schema_errors(value[i], schema.get("items", {}), at + "[" + str(i) + "]"))
	return errors

static func normalize(value: Variant, schema: Dictionary) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key in value:
			result[key] = normalize(value[key], schema.get("properties", {}).get(key, {}))
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(normalize(item, schema.get("items", {})))
		return result
	var kind: Variant = schema.get("type")
	if kind is String and kind == "integer":
		return int(value)
	if kind is String and kind == "number":
		return float(value)
	return value

func region(region_id: String) -> Dictionary:
	for row: Dictionary in documents.regions.get("regions", []):
		if row.region_id == region_id:
			return row.duplicate(true)
	return {}

func region_rect(region_id: String) -> Rect2:
	var row := region(region_id)
	if row.is_empty():
		return Rect2()
	var b: Array = row.bounds
	return Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))

func entity(entity_id: String) -> Dictionary:
	for row: Dictionary in documents.world.get("entities", []):
		if row.entity_instance_id == entity_id:
			return row.duplicate(true)
	return {}

func behavior(profile_id: String) -> Dictionary:
	for row: Dictionary in documents.behaviors.get("profiles", []):
		if row.profile_id == profile_id:
			return row.duplicate(true)
	return {}

func binding(entity_id: String) -> Dictionary:
	for row: Dictionary in documents.asset_usage.get("bindings", []):
		if row.entity_instance_id == entity_id:
			return row.duplicate(true)
	return {}

static func _unique(items: Array) -> bool:
	var seen: Dictionary = {}
	for item in items:
		if seen.has(item):
			return false
		seen[item] = true
	return true

func validate_all(pack: HuiAssetPack) -> Array[String]:
	var errors: Array[String] = []
	for name: String in DOCUMENTS:
		errors.append_array(schema_errors(documents[name], schemas[name], name))
	if not errors.is_empty():
		return errors
	var world: Dictionary = documents.world
	if not _unique(world.region_ids) or world.region_ids.size() != REGION_IDS.size():
		errors.append("world: region ids must be unique")
	for key: String in REGION_IDS:
		if key not in world.region_ids:
			errors.append("world: missing region " + key)
	if world.initial_region_id not in world.region_ids:
		errors.append("world: unknown initial region")
	var graph: Dictionary = {}
	for key: String in world.region_ids:
		graph[key] = []
	var edges: Dictionary = {}
	for edge: Dictionary in world.connections:
		var a: String = edge.from_region
		var b: String = edge.to_region
		if not graph.has(a) or not graph.has(b) or a == b:
			errors.append("world: invalid connection")
			continue
		var pair: Array = [a, b]
		pair.sort()
		var token: String = ":".join(pair)
		if edges.has(token):
			errors.append("world: duplicate connection")
		edges[token] = true
		graph[a].append(b)
		graph[b].append(a)
	var visited: Array = []
	var pending: Array = [world.initial_region_id]
	while not pending.is_empty():
		var key: String = pending.pop_back()
		if key in visited or not graph.has(key):
			continue
		visited.append(key)
		pending.append_array(graph[key])
	if visited.size() != REGION_IDS.size():
		errors.append("world: disconnected region graph")
	var environment_ids: Array = []
	for environment: Dictionary in documents.audio.environments:
		environment_ids.append(environment.environment_id)
		for item: Dictionary in environment.beds + environment.events:
			if pack.metadata(item.asset_id).get("kind") != "audio":
				errors.append("audio: invalid asset " + item.asset_id)
			var use := binding(item.entity_instance_id)
			if use.is_empty() or use.asset_id != item.asset_id:
				errors.append("audio: resource must use its reviewed entity binding")
		for bed: Dictionary in environment.beds:
			if bed.asset_id.begins_with("hui.m4b.audio.original."):
				errors.append("audio: original event is not an ambient loop")
	if not _unique(environment_ids):
		errors.append("audio: duplicate environment")
	var region_ids: Array = []
	var listed_entities: Array = []
	for row: Dictionary in documents.regions.regions:
		region_ids.append(row.region_id)
		if row.region_id not in world.region_ids or row.bounds[2] <= 0 or row.bounds[3] <= 0:
			errors.append("regions: invalid id/bounds")
		if row.audio_environment_id not in environment_ids:
			errors.append("regions: unknown audio environment")
		for key: String in row.entity_ids:
			if entity(key).get("region_id") != row.region_id:
				errors.append("regions: invalid entity ownership")
		listed_entities.append_array(row.entity_ids)
	if not _unique(region_ids) or not _unique(listed_entities):
		errors.append("regions: duplicate id or entity")
	if region_ids.size() != world.region_ids.size():
		errors.append("regions: registry coverage")
	var profile_ids: Array = []
	for profile: Dictionary in documents.behaviors.profiles:
		profile_ids.append(profile.profile_id)
		var metadata := pack.metadata(profile.asset_id)
		if metadata.get("kind") != "animation" or not _unique(profile.states):
			errors.append("behaviors: invalid animation/profile")
		for state: String in profile.states:
			if state not in metadata.get("animation_states", []):
				errors.append("behaviors: unsupported state")
	if not _unique(profile_ids):
		errors.append("behaviors: duplicate profile")
	var entity_ids: Array = []
	for row: Dictionary in world.entities:
		entity_ids.append(row.entity_instance_id)
		if row.entity_instance_id not in listed_entities or not region_rect(row.region_id).has_point(Vector2(row.position[0], row.position[1])):
			errors.append("entities: invalid region/position")
		if row.behavior_profile_id != null:
			var profile := behavior(row.behavior_profile_id)
			if profile.is_empty() or profile.asset_id != binding(row.entity_instance_id).get("asset_id"):
				errors.append("entities: wrong behavior profile")
			else:
				for state: String in profile.states:
					if state not in binding(row.entity_instance_id).allowed_actions:
						errors.append("entities: behavior state outside usage scope")
	if not _unique(entity_ids) or entity_ids.size() != listed_entities.size():
		errors.append("entities: duplicate/missing instance")
	var binding_ids: Array = []
	for use: Dictionary in documents.asset_usage.bindings:
		binding_ids.append(use.entity_instance_id)
		errors.append_array(validate_binding(use, pack))
	if not _unique(binding_ids) or binding_ids.size() != entity_ids.size():
		errors.append("usage: coverage/duplicate")
	for key: String in entity_ids:
		if key not in binding_ids:
			errors.append("usage: unbound entity")
	# No verified knowledge has been supplied in this stage; do not self-certify it.
	if not world.verified_knowledge_ids.is_empty():
		errors.append("world: knowledge approval not implemented in M5-A")
	return errors

func validate_binding(use: Dictionary, pack: HuiAssetPack) -> Array[String]:
	var errors: Array[String] = []
	var metadata := pack.metadata(use.asset_id)
	if metadata.is_empty():
		return ["usage: unknown or non-runtime asset " + str(use.asset_id)]
	if metadata.quality_status != "runtime_ready" or metadata.ai_callable != false:
		errors.append("usage: invalid runtime/AI status")
	if metadata.technical.get("role") == "animation_frame_dependency":
		errors.append("usage: frame dependency cannot be an entity")
	if metadata.category == "knowledge":
		errors.append("usage: scientific illustration not approved for an entity")
	if use.review_basis.asset_sha256 != metadata.runtime_sha256:
		errors.append("usage: reviewed version hash mismatch")
	if entity(use.entity_instance_id).is_empty():
		errors.append("usage: unknown entity")
	if not _unique(use.allowed_actions):
		errors.append("usage: duplicate actions")
	if metadata.kind == "animation":
		for state: String in use.allowed_actions:
			if state not in metadata.animation_states:
				errors.append("usage: unsupported declared state")
		if use.fallback_action == null or use.fallback_action not in use.allowed_actions:
			errors.append("usage: invalid fallback")
	else:
		var expected: Array = ["preview"] if metadata.kind == "audio" else ["inspect"]
		if use.allowed_actions != expected:
			errors.append("usage: invalid non-animation actions")
	if metadata.kind != "animation" and use.fallback_action != null:
		errors.append("usage: static asset cannot have animation fallback")
	var height: float = use.display_height
	var recommended: Array = metadata.technical.get("display", {}).get("visible_height_px", [])
	if not recommended.is_empty() and (height < float(recommended.min()) or height > float(recommended.max())):
		errors.append("usage: display size outside documented scope")
	if metadata.kind == "audio" and height != 0:
		errors.append("usage: audio has no display size")
	if metadata.kind in ["texture", "animation"] and height <= 0:
		errors.append("usage: missing visual size")
	if use.asset_id == "hui.m4b.stream.r3.v1" and height != 300:
		errors.append("usage: preserve R3 foundation size 430x300")
	var collision: Dictionary = use.collision_usage
	if collision.purpose == "none" and collision.profile != "none":
		errors.append("usage: collision profile without purpose")
	if collision.purpose == "ground_footprint_fixture":
		var correct: bool = collision.profile == "rock_ground_capsule" and use.asset_id == "hui.m4b.x01.large_rock.v1"
		correct = correct or (collision.profile == "tree_ground_circle" and use.asset_id.begins_with("hui.m4b.tree.ancient."))
		if not correct:
			errors.append("usage: collision purpose not supported")
	return errors

func validate_session(value: Variant) -> Array[String]:
	var errors := schema_errors(value, schemas.session, "session")
	if not errors.is_empty():
		return errors
	var state: Dictionary = value
	if state.content_version != documents.world.content_version or state.world_id != documents.world.world_id:
		errors.append("session: content mismatch")
	if state.region_id not in documents.world.region_ids or not region_rect(state.region_id).has_point(Vector2(state.fox_position[0], state.fox_position[1])):
		errors.append("session: invalid fox region/position")
	if absf(state.fox_direction[0]) + absf(state.fox_direction[1]) != 1.0 or (state.fox_direction[0] != 0 and state.fox_direction[1] != 0):
		errors.append("session: cardinal facing required")
	var visited: Array = state.exploration_state.visited_regions
	if not _unique(visited) or state.region_id not in visited:
		errors.append("session: invalid visited regions")
	for key: String in visited:
		if key not in documents.world.region_ids:
			errors.append("session: unknown visited region")
	var cells: Array = []
	for cell: Dictionary in state.exploration_state.revealed_cells:
		var rect := region_rect(cell.region_id)
		var token := "%s:%s:%s" % [cell.region_id, int(cell.x), int(cell.y)]
		if cell.region_id not in visited or cell.x >= ceilf(rect.size.x / 64.0) or cell.y >= ceilf(rect.size.y / 64.0):
			errors.append("session: invalid exploration cell")
		cells.append(token)
	if not _unique(cells):
		errors.append("session: duplicate exploration cell")
	var colored: Array = []
	for row: Dictionary in state.exploration_state.color_stages:
		colored.append(row.entity_instance_id)
		if entity(row.entity_instance_id).is_empty():
			errors.append("session: unknown color target")
	if not _unique(colored) or not _unique(state.observed_entities):
		errors.append("session: duplicate color/observation")
	for key: String in state.observed_entities:
		if entity(key).is_empty():
			errors.append("session: unknown observed entity")
	var perceived: Array = []
	for row: Dictionary in state.perception_progress:
		perceived.append(row.entity_instance_id + ":" + row.mode)
		if entity(row.entity_instance_id).is_empty():
			errors.append("session: unknown perception target")
	if not _unique(perceived):
		errors.append("session: duplicate perception")
	var animals: Array = []
	for row: Dictionary in state.animal_states:
		animals.append(row.entity_instance_id)
		var instance := entity(row.entity_instance_id)
		var profile := behavior(row.behavior_profile_id)
		if instance.is_empty() or profile.is_empty():
			errors.append("session: unknown animal/profile")
			continue
		if instance.behavior_profile_id != row.behavior_profile_id or row.state not in profile.states or not region_rect(instance.region_id).has_point(Vector2(row.position[0], row.position[1])):
			errors.append("session: invalid animal state")
	if not _unique(animals) or not _unique(state.discovered_knowledge):
		errors.append("session: duplicate animal/knowledge")
	for key: String in state.discovered_knowledge:
		if key not in documents.world.verified_knowledge_ids:
			errors.append("session: knowledge not verified")
	var records: Array = []
	for row: Dictionary in state.experience_records:
		records.append(row.record_id)
		if row.region_id not in visited or row.world_seconds > state.world_time.elapsed_seconds:
			errors.append("session: invalid experience time/region")
		if row.entity_instance_id != null and entity(row.entity_instance_id).is_empty():
			errors.append("session: unknown experience entity")
		if (row.knowledge_id != null and row.knowledge_id not in state.discovered_knowledge) or (row.kind == "knowledge" and row.knowledge_id == null):
			errors.append("session: invalid knowledge experience")
	if not _unique(records):
		errors.append("session: duplicate experience record")
	return errors
