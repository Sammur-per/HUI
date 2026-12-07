class_name FoxWorldSession
extends RefCounted

signal replaced
const VERSION := 1
var contracts: FoxWorldContracts
var last_errors: Array[String] = []
var _state: Dictionary = {}

func _init(configuration: FoxWorldContracts) -> void:
	contracts = configuration
	reset(int(contracts.documents.world.world_seed))

func reset(seed_value: int) -> bool:
	var region_id: String = contracts.documents.world.initial_region_id
	var rect := contracts.region_rect(region_id)
	var candidate := {
		"schema_version": VERSION,
		"session_id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"world_id": contracts.documents.world.world_id,
		"content_version": contracts.documents.world.content_version,
		"world_seed": seed_value,
		"region_id": region_id,
		"fox_position": [rect.position.x + 240.0, rect.position.y + 400.0],
		"fox_direction": [1.0, 0.0],
		"awakening_progress": {"phase": "not_started", "step": 0},
		"world_time": {"elapsed_seconds": 0.0, "day_phase": 0.15},
		"weather_state": {"kind": "clear", "strength": 0.0, "remaining_seconds": 0.0},
		"exploration_state": {"visited_regions": [region_id], "revealed_cells": [], "color_stages": []},
		"perception_progress": [],
		"observed_entities": [],
		"animal_states": [],
		"discovered_knowledge": [],
		"experience_records": []
	}
	return restore(candidate)

func snapshot() -> Dictionary:
	return _state.duplicate(true)

func restore(value: Variant) -> bool:
	last_errors = contracts.validate_session(value)
	if not last_errors.is_empty():
		return false
	_state = FoxWorldContracts.normalize(value, contracts.schemas.session)
	replaced.emit()
	return true

func serialize() -> String:
	return JSON.stringify(_state, "", true, true)

func deserialize(text: String) -> bool:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		last_errors = ["session: invalid JSON"]
		return false
	return restore(parser.data)

func update_fox(region_id: String, point: Vector2, facing: Vector2) -> bool:
	var candidate := snapshot()
	candidate.region_id = region_id
	candidate.fox_position = [point.x, point.y]
	candidate.fox_direction = [facing.x, facing.y]
	if region_id not in candidate.exploration_state.visited_regions:
		candidate.exploration_state.visited_regions.append(region_id)
	return restore(candidate)
