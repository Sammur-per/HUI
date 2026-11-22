extends Node

signal act_changed(act: int)
signal state_replaced

const Data = preload("res://scripts/core/world_data.gd")
const Chapter = preload("res://scripts/core/act1_data.gd")
const TIMES := ["清晨", "上午", "正午", "黄昏", "入夜"]
const LEGACY_FIELDS := ["act", "time_of_day", "satiety", "alertness", "food_count", "player_position", "wish", "left_acorn_for_squirrel", "talked_to_hare", "hide_duration", "hid_in_time", "gave_food_to_mother", "relations", "event_log"]
const FIELDS := LEGACY_FIELDS + ["act_progress"]
const FLAGS := ["left_acorn_for_squirrel", "talked_to_hare", "hid_in_time", "gave_food_to_mother"]
var _state: Dictionary
var _event_ids: Array = []
var _spawn := Vector2.ZERO
var _bounds := Rect2()
var _initialized := false
var _intro_count := 0
var _route_length := 0.0
var _berry_count := 0

func _ready() -> void:
	if not initialize():
		get_tree().quit(1)

func initialize() -> bool:
	if _initialized:
		return true
	var catalog := Data.read_json("res://data/events.json")
	var map_data := Data.read_json("res://data/maps/autumn_forest.json")
	var tuning := Data.read_json("res://data/tuning.json")
	if not validate_catalog(catalog) or not Data.validate_map(map_data) or not Data.validate_tuning(tuning):
		push_error("M2 invalid events, map or tuning data")
		return false
	_event_ids = catalog.events.duplicate()
	var chapter := Chapter.load_all()
	if not Chapter.validate(chapter, tuning, Vector2(map_data.size[0], map_data.size[1]), _event_ids):
		push_error("M3 invalid chapter data or references")
		return false
	if not Act2Data.validate(Act2Data.load_all(), tuning, Vector2(map_data.size[0], map_data.size[1]), _event_ids):
		push_error("M4 invalid chapter data or references")
		return false
	_intro_count = chapter.intro.lines.size()
	_route_length = Chapter.path_length(chapter.act.mother_path)
	_berry_count = int(chapter.interactables.objects[0].quantity)
	_spawn = Vector2(map_data.spawn[0], map_data.spawn[1])
	var border: float = 24 + tuning.player.collision_radius
	_bounds = Rect2(Vector2.ONE * border, Vector2(map_data.size[0], map_data.size[1]) - Vector2.ONE * border * 2)
	_initialized = true
	reset()
	return true

static func exact_keys(value: Variant, keys: Array) -> bool:
	if not value is Dictionary or value.size() != keys.size():
		return false
	for key in keys:
		if not value.has(key):
			return false
	return true

static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return Data.number(value, minimum, maximum) and float(value) == floorf(float(value))

static func validate_catalog(catalog: Variant) -> bool:
	if not exact_keys(catalog, ["events"]) or not catalog.events is Array or catalog.events.is_empty():
		return false
	var pattern := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	var seen := {}
	for id in catalog.events:
		if not id is String or pattern.search(id) == null or seen.has(id):
			return false
		seen[id] = true
	return true

func reset() -> void:
	_state = {
		"act": 1, "time_of_day": TIMES[0], "satiety": 70.0, "alertness": 10.0,
		"food_count": 0, "player_position": {"x": _spawn.x, "y": _spawn.y},
		"wish": "天黑之前，带一点吃的回去", "left_acorn_for_squirrel": false,
		"talked_to_hare": false, "hide_duration": 0.0, "hid_in_time": false,
		"gave_food_to_mother": false, "relations": {"mother": 0.0}, "event_log": [],
		"act_progress": default_progress()
	}
	state_replaced.emit()

func snapshot() -> Dictionary:
	return _state.duplicate(true)

func get_act() -> int:
	return int(_state.act)

func get_time_of_day() -> String:
	return _state.time_of_day

func get_player_position() -> Vector2:
	return Vector2(_state.player_position.x, _state.player_position.y)

func get_event_log() -> Array:
	return _state.event_log.duplicate(true)

func _valid_position(value: Variant) -> bool:
	if not exact_keys(value, ["x", "y"]):
		return false
	return Data.number(value.x, _bounds.position.x - 0.1, _bounds.end.x + 0.1) and Data.number(value.y, _bounds.position.y - 0.1, _bounds.end.y + 0.1)

func validate_snapshot(value: Variant) -> bool:
	if not exact_keys(value, FIELDS) or not integer(value.act, 1, 5):
		return false
	if value.time_of_day != TIMES[int(value.act) - 1] or not _valid_position(value.player_position):
		return false
	if not Data.number(value.satiety, 0, 100) or not Data.number(value.alertness, 0, 100):
		return false
	if not integer(value.food_count, 0, 2147483647) or not Data.number(value.hide_duration, 0, INF):
		return false
	if not value.wish is String or value.wish.strip_edges().is_empty():
		return false
	for flag in FLAGS:
		if not value[flag] is bool:
			return false
	if not exact_keys(value.relations, ["mother"]) or not Data.number(value.relations.mother, -100, 100):
		return false
	if not value.event_log is Array:
		return false
	if not exact_keys(value.act_progress, ["1", "2"]) or not Act2Data.valid_progress(value.act_progress["2"]):
		return false
	var progress: Variant = value.act_progress["1"]
	if not exact_keys(progress, ["intro_index", "mother_route_distance", "berries_remaining"]):
		return false
	if not integer(progress.intro_index, 0, _intro_count) or not integer(progress.berries_remaining, 0, _berry_count) or not Data.number(progress.mother_route_distance, 0, _route_length):
		return false
	for event in value.event_log:
		if not exact_keys(event, ["id", "act", "time_of_day", "description"]):
			return false
		if not event.id is String or not event.id in _event_ids or not integer(event.act, 1, 5):
			return false
		if event.time_of_day != TIMES[int(event.act) - 1] or not event.description is String or event.description.strip_edges().is_empty():
			return false
	return true

func restore(value: Variant) -> bool:
	if not validate_snapshot(value):
		return false
	_state = _normalize(value)
	state_replaced.emit()
	return true

func _normalize(value: Dictionary) -> Dictionary:
	var result := value.duplicate(true)
	result.act = int(result.act)
	result.food_count = int(result.food_count)
	for field in ["satiety", "alertness", "hide_duration"]:
		result[field] = float(result[field])
	result.relations.mother = float(result.relations.mother)
	result.player_position.x = float(result.player_position.x)
	result.player_position.y = float(result.player_position.y)
	result.act_progress["1"].intro_index = int(result.act_progress["1"].intro_index)
	result.act_progress["1"].berries_remaining = int(result.act_progress["1"].berries_remaining)
	result.act_progress["1"].mother_route_distance = float(result.act_progress["1"].mother_route_distance)
	for event in result.event_log:
		event.act = int(event.act)
	return result

func set_value(field: String, value: Variant) -> bool:
	if field in ["act", "time_of_day", "event_log", "player_position"] or not field in FIELDS:
		return false
	var candidate := snapshot()
	candidate[field] = value
	if not validate_snapshot(candidate):
		return false
	_state = _normalize(candidate)
	return true

func update_player_position(point: Vector2) -> bool:
	var value := {"x": point.x, "y": point.y}
	if not _valid_position(value):
		return false
	_state.player_position = value
	return true

func change_act(value: Variant) -> bool:
	if not integer(value, 1, 5):
		return false
	if get_act() == int(value):
		return true
	_state.act = int(value)
	_state.time_of_day = TIMES[int(value) - 1]
	act_changed.emit(int(value))
	return true

func log_event(id: String, description: String) -> bool:
	if not id in _event_ids or description.strip_edges().is_empty():
		push_warning("HUI_EVENT rejected id=" + id + ": not whitelisted or empty description")
		return false
	_state.event_log.append({"id": id, "act": get_act(), "time_of_day": get_time_of_day(), "description": description})
	return true

func default_progress() -> Dictionary:
	return {"1": {"intro_index": 0, "mother_route_distance": 0.0, "berries_remaining": _berry_count}, "2": Act2Data.default_progress()}

func migrate_v2(value: Variant) -> Dictionary:
	if not exact_keys(value, FIELDS) or not exact_keys(value.act_progress, ["1"]):
		return {}
	var upgraded: Dictionary = value.duplicate(true)
	upgraded.act_progress["2"] = Act2Data.default_progress()
	return upgraded if validate_snapshot(upgraded) else {}

func migrate_v1(value: Variant) -> Dictionary:
	if not exact_keys(value, LEGACY_FIELDS):
		return {}
	var upgraded: Dictionary = value.duplicate(true)
	upgraded.act_progress = default_progress()
	return upgraded if validate_snapshot(upgraded) else {}

func has_event(id: String) -> bool:
	for event in _state.event_log:
		if event.id == id:
			return true
	return false

func get_progress(act := 1) -> Dictionary:
	return _state.act_progress.get(str(act), {}).duplicate(true)

func update_progress(field: String, value: Variant, act := 1) -> bool:
	if act == 2:
		var candidate: Dictionary = get_progress(2)
		if not candidate.has(field):
			return false
		candidate[field] = value
		if not Act2Data.valid_progress(candidate):
			return false
		_state.act_progress["2"] = candidate
		return true
	if act != 1:
		return false
	var valid := false
	match field:
		"intro_index": valid = integer(value, 0, _intro_count)
		"berries_remaining": valid = integer(value, 0, _berry_count)
		"mother_route_distance": valid = Data.number(value, 0, _route_length)
	if valid:
		_state.act_progress["1"][field] = float(value) if field == "mother_route_distance" else int(value)
	return valid
