class_name FoxWorldAssetAccess
extends RefCounted
## The game-facing scope adapter. No arbitrary asset-path load method.
const SCOPE := "foundation_validation"
var errors: Array[String] = []
var _pack: HuiAssetPack
var _bindings: Dictionary = {}

func _init(pack: HuiAssetPack, contracts: FoxWorldContracts) -> void:
	_pack = pack
	errors = contracts.validate_all(pack)
	if not errors.is_empty():
		return
	for use: Dictionary in contracts.documents.asset_usage.bindings:
		_bindings[use.entity_instance_id] = use.duplicate(true)

func metadata(asset_id: String) -> Dictionary:
	# Read-only metadata is not an entity or AI permission grant.
	return _pack.metadata(asset_id)

func usage(entity_id: String) -> Dictionary:
	return _bindings.get(entity_id, {}).duplicate(true)

func _deny(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "degraded": false}

func resolve_entity(entity_id: String, requested_action := "", scene_scope := SCOPE, requested_height := -1.0) -> Dictionary:
	if not errors.is_empty():
		return _deny("invalid_configuration")
	if scene_scope != SCOPE:
		return _deny("scene_scope_forbidden")
	if not _bindings.has(entity_id):
		return _deny("unknown_entity")
	var use: Dictionary = _bindings[entity_id]
	if requested_height >= 0 and not is_equal_approx(requested_height, float(use.display_height)):
		return _deny("display_size_locked")
	var row := _pack.metadata(use.asset_id)
	if row.is_empty() or row.get("quality_status") != "runtime_ready" or row.get("ai_callable") != false:
		return _deny("not_runtime")
	if row.technical.get("role") == "animation_frame_dependency":
		return _deny("frame_dependency_not_entity")
	if row.runtime_sha256 != use.review_basis.asset_sha256:
		return _deny("reviewed_version_changed")
	var action: String = use.allowed_actions[0] if requested_action.is_empty() else requested_action
	var degraded := false
	if action not in use.allowed_actions:
		# Unsupported animation can fall back. A known but disallowed state cannot.
		if row.kind == "animation" and action not in row.animation_states and use.fallback_action != null:
			action = use.fallback_action
			degraded = true
		else:
			return _deny("action_not_permitted")
	var resource := _pack.get_resource(use.asset_id)
	if resource == null:
		return _deny("resource_missing")
	if row.kind == "animation" and (not resource is SpriteFrames or not resource.has_animation(action)):
		return _deny("animation_resource_mismatch")
	return {"ok": true, "reason": "unsupported_state_fallback" if degraded else "allowed", "degraded": degraded,
		"asset_id": use.asset_id, "action": action, "resource": resource,
		"display_height": use.display_height, "pivot": row.pivot.duplicate(),
		"collision_usage": use.collision_usage.duplicate(true), "scene_scope": SCOPE,
		"production_cycle_verified": row.technical.get("production_cycle_verified", false)}

func instantiate_entity(entity_id: String, scene_scope := SCOPE) -> Node:
	var result := resolve_entity(entity_id, "", scene_scope)
	if not result.ok or not result.resource is PackedScene:
		return null
	var instance: Node = result.resource.instantiate()
	_isolate_materials(instance)
	return instance

func _isolate_materials(node: Node) -> void:
	if node is CanvasItem and node.material != null:
		node.material = node.material.duplicate()
	for child in node.get_children():
		_isolate_materials(child)

func animation_frame(entity_id: String, state: String, index: int) -> Dictionary:
	var result := resolve_entity(entity_id, state)
	if not result.ok or not result.resource is SpriteFrames:
		return _deny("animation_request_rejected")
	var layers := _pack.animation_frame_layers(result.asset_id, result.action, index)
	if layers.is_empty():
		return _deny("frame_index_or_layers_invalid")
	result.layers = layers
	return result

func cache_stats() -> Dictionary:
	return _pack.cache_stats()

func resolve_for_ai(_asset_id: String) -> Resource:
	return null
