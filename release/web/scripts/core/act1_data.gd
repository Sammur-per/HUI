class_name Act1Data
extends RefCounted

const Data = preload("res://scripts/core/world_data.gd")

static func load_all() -> Dictionary:
	return {"intro": Data.read_json("res://data/intro.json"), "interactables": Data.read_json("res://data/interactables.json"), "dialogue": Data.read_json("res://data/dialogue.json"), "scents": Data.read_json("res://data/scents.json"), "act": Data.read_json("res://data/acts/act1.json")}

static func valid_path(value: Variant, bounds: Vector2) -> bool:
	if not value is Array or value.size() < 2:
		return false
	for point in value:
		if not Data.point(point, bounds):
			return false
	return path_length(value) > 1

static func path_length(path: Array) -> float:
	var length := 0.0
	for index in range(1, path.size()):
		length += Vector2(path[index][0], path[index][1]).distance_to(Vector2(path[index - 1][0], path[index - 1][1]))
	return length

static func path_point(path: Array, distance: float) -> Vector2:
	var left := maxf(0, distance)
	for index in range(1, path.size()):
		var start := Vector2(path[index - 1][0], path[index - 1][1])
		var end := Vector2(path[index][0], path[index][1])
		var length := start.distance_to(end)
		if left <= length:
			return start.lerp(end, left / maxf(length, 0.001))
		left -= length
	return Vector2(path[-1][0], path[-1][1])

static func validate(data: Dictionary, tuning: Dictionary, bounds: Vector2, events: Array) -> bool:
	if not data.intro.get("lines") is Array or data.intro.lines.size() != 10:
		return false
	var ids := {}
	var wishes := 0
	for line in data.intro.lines:
		if not line is Dictionary or not line.get("id") is String or not line.get("text") is String or not line.get("is_wish") is bool:
			return false
		if line.id.is_empty() or line.text.strip_edges().is_empty() or ids.has(line.id):
			return false
		ids[line.id] = true
		wishes += int(line.is_wish)
	if wishes != 2 or not data.interactables.get("objects") is Array or data.interactables.objects.size() < 2:
		return false
	var item: Variant = data.interactables.objects[0]
	if not item is Dictionary or item.get("type") != "berry" or not item.get("id") is String:
		return false
	if not Data.point(item.get("position"), bounds) or not Data.number(item.get("trigger_radius"), 40, 160):
		return false
	if not item.get("prompt") is String or item.prompt.is_empty() or not Data.number(item.get("quantity"), 1, 10) or float(item.quantity) != floorf(item.quantity):
		return false
	if not item.get("result_event_id") in events or not item.get("first_result_event_id") in events:
		return false
	var act: Dictionary = data.act
	if act.get("berry_id") != item.id or act.get("next_act") != 2 or not Data.point(act.get("mother_position"), bounds) or not valid_path(act.get("mother_path"), bounds):
		return false
	if act.mother_path[0] != act.mother_position or not data.dialogue.has(act.get("dialogue_id")):
		return false
	if not act.get("text") is Dictionary:
		return false
	for key in ["hint", "continuation", "skip", "continue", "ate_feedback"]:
		if not act.text.get(key) is String or act.text[key].is_empty():
			return false
	if not act.text.get("events") is Dictionary:
		return false
	for id in ["prologue_done", "met_mother", "mother_left", "smelled_berry", "ate_first_berry", "ate_berry", "act1_done"]:
		if not id in events or not act.text.events.get(id) is String or act.text.events[id].is_empty():
			return false
	for dialogue in data.dialogue.values():
		if not dialogue is Dictionary or not dialogue.get("speaker") is String or not dialogue.get("text") is String or dialogue.text.is_empty():
			return false
	if not data.scents.get("sources") is Array or data.scents.sources.size() < 3:
		return false
	ids.clear()
	for scent in data.scents.sources:
		if not scent is Dictionary or not scent.get("id") is String or ids.has(scent.id) or not scent.get("source_id") in [item.id, "mother", "squirrel_acorn", "creek_vole"]:
			return false
		if not scent.get("color") is String or not Color.html_is_valid(scent.color) or not Data.number(scent.get("width"), 1, 6) or not valid_path(scent.get("path"), bounds):
			return false
		ids[scent.id] = true
	return Data.validate_tuning(tuning)
