class_name RArtSampleContracts
extends FoxWorldContracts
## Only the isolated R scene constructs this subtype. Base schemas remain untouched.
const BASIS := "M5-B1-R user authorized isolated sample; no production approval"
var sample_scope: Dictionary = {}

func _init() -> void:
	super()
	sample_scope = read_json("res://data/fox_world_m5/b1r/sample_scope.json")
	# Detached schema copies belong to this fixture only, never written to defaults.
	schemas.world.properties.entities.maxItems = 128
	schemas.asset_usage.properties.bindings.maxItems = 128
	schemas.asset_usage.properties.bindings.items.properties.display_height.maximum = 560
	schemas.regions.properties.regions.items.properties.entity_ids.maxItems = 128
	schemas.asset_usage.properties.bindings.items.properties.review_basis.properties.scope.enum = [BASIS]

func detached_copy() -> FoxWorldContracts:
	var copy := RArtSampleContracts.new()
	copy.documents = documents.duplicate(true)
	copy.schemas = schemas.duplicate(true)
	copy.sample_scope = sample_scope.duplicate(true)
	return copy

func validate_all(pack: HuiAssetPack) -> Array[String]:
	var errors := super.validate_all(pack)
	if sample_scope.get("authorization") != "user_explicit_isolated_sample_only" or sample_scope.get("max_instances") != 128 or sample_scope.get("formal_runtime_promotion") != false or sample_scope.get("ai_callable") != false:
		errors.append("R: invalid isolated grant")
	if documents.world.entities.size() > 128:
		errors.append("R: instance cap exceeded")
	var expected: Array = []
	for use: Dictionary in read_json("res://data/fox_world_m5/b1/layout_a.json").placements:
		if use.asset_id not in expected:
			expected.append(use.asset_id)
	for use: Dictionary in read_json("res://data/fox_world_m5/b1r/binding_requests_web.json" if OS.has_feature("web") else "res://docs/fox_world_m5/b1r/proposal/binding_requests.json").requests:
		if use.asset_id not in expected:
			expected.append(use.asset_id)
	var declared: Array = []
	for use: Dictionary in sample_scope.get("assets", []):
		declared.append(use.asset_id)
		if use.asset_id not in expected:
			errors.append("R: unapproved extra ID")
	if not _unique(declared) or declared.size() != expected.size():
		errors.append("R: sample grant coverage mismatch")
	return errors

func validate_binding(use: Dictionary, pack: HuiAssetPack) -> Array[String]:
	var errors: Array[String] = []
	var row := pack.metadata(use.asset_id)
	if row.is_empty():
		return ["R: unknown asset"]
	var grant: Dictionary = {}
	for item: Dictionary in sample_scope.get("assets", []):
		if item.asset_id == use.asset_id:
			grant = item
	if grant.is_empty() or grant.get("asset_sha256") != row.runtime_sha256:
		errors.append("R: asset outside authorized sample/hash")
	if row.quality_status != "runtime_ready" or row.ai_callable != false or row.technical.get("role") == "animation_frame_dependency" or row.category == "knowledge":
		errors.append("R: forbidden role/status")
	if use.review_basis.asset_sha256 != row.runtime_sha256 or use.review_basis.scope != BASIS or "docs/fox_world_m5/b1r/sample/authorization.md" not in use.review_basis.evidence:
		errors.append("R: missing scoped review evidence")
	if use.scene_usage != FoxWorldAssetAccess.SCOPE or entity(use.entity_instance_id).is_empty():
		errors.append("R: unknown instance or scene scope")
	if not _unique(use.allowed_actions):
		errors.append("R: duplicate actions")
	if row.kind == "animation":
		if use.allowed_actions != actor_actions(use) or use.fallback_action != "idle":
			errors.append("R: actor states limited to existing idle/walk")
		for state: String in use.allowed_actions:
			if state not in row.animation_states:
				errors.append("R: unsupported state")
	elif use.allowed_actions != (["preview"] if row.kind == "audio" else ["inspect"]) or use.fallback_action != null:
		errors.append("R: invalid static action")
	var height: float = use.display_height
	if use.asset_id.begins_with("hui.m4b.tree.ancient."):
		if height < 390 or height > 560:
			errors.append("R: ancient size outside experiment")
	else:
		var sizes: Array = row.technical.get("display", {}).get("visible_height_px", [])
		if not sizes.is_empty() and (height < float(sizes.min()) or height > float(sizes.max())):
			errors.append("R: display outside original limits")
	if row.kind == "audio" and height != 0 or row.kind in ["texture", "animation"] and height <= 0:
		errors.append("R: invalid visual height")
	if use.asset_id == "hui.m4b.stream.r3.v1" and height != 300:
		errors.append("R: R3 source size locked")
	var collision: Dictionary = use.collision_usage
	if collision.purpose == "none":
		if collision.profile != "none":
			errors.append("R: collision without purpose")
	elif collision.purpose == "ground_footprint_fixture":
		var tree: bool = use.asset_id.begins_with("hui.m4b.tree.ancient.") or use.asset_id in ["hui.m4b.x01.oak.v1", "hui.m4b.x01.pine.v1", "hui.m4b.x01.sapling.v1"]
		if not (tree and collision.profile == "tree_ground_circle" or use.asset_id == "hui.m4b.x01.large_rock.v1" and collision.profile == "rock_ground_capsule"):
			errors.append("R: unsupported collision")
	else:
		errors.append("R: invalid collision purpose")
	return errors

func actor_actions(_use: Dictionary) -> Array:
	return ["idle","walk"]
