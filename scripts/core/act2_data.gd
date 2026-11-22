class_name Act2Data
extends RefCounted

static func load_all() -> Dictionary:
	var shared := Act1Data.load_all()
	shared.act = WorldData.read_json("res://data/acts/act2.json")
	return shared

static func default_progress() -> Dictionary:
	return {"dialogue_done": false, "choice_done": false, "choice": "", "acorn_present": true}

static func valid_progress(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 4:
		return false
	for key in ["dialogue_done", "choice_done", "acorn_present"]:
		if not value.get(key) is bool:
			return false
	if not value.get("choice") is String:
		return false
	if value.choice_done:
		return value.choice in ["take", "leave"] and not value.acorn_present and value.dialogue_done
	return value.choice == "" and value.acorn_present

static func validate(data: Dictionary, tuning: Dictionary, bounds: Vector2, events: Array) -> bool:
	for key in ["act", "interactables", "scents", "dialogue"]:
		if not data.get(key) is Dictionary:
			return false
	var act: Dictionary = data.act
	if not WorldData.point(act.get("squirrel_position"), bounds) or not WorldData.number(act.get("next_act"), 3, 3):
		return false
	if not Act1Data.valid_path(act.get("approach_path"), bounds) or act.approach_path[-1] != act.squirrel_position:
		return false
	if not act.get("rustle_points") is Array or act.rustle_points.size() > 3:
		return false
	for point in act.rustle_points:
		if not WorldData.point(point, bounds):
			return false
	if not data.interactables.get("objects") is Array:
		return false
	var found := 0
	var acorn_position: Array = []
	for item in data.interactables.objects:
		if not item is Dictionary:
			return false
		if item.get("id") == act.get("acorn_id"):
			found += 1
			if item.get("type") != "acorn" or not WorldData.number(item.get("quantity"), 1, 1) or not WorldData.point(item.get("position"), bounds):
				return false
			if not WorldData.number(item.get("trigger_radius"), 40, 160) or not item.get("prompt") is String or item.prompt.is_empty():
				return false
			if item.get("result_event_ids") != ["took_acorn", "left_acorn"]:
				return false
			acorn_position = item.position
	if found != 1 or not data.dialogue.has(act.get("dialogue_id")):
		return false
	if not act.get("text") is Dictionary:
		return false
	for key in ["entry_hint", "continuation"]:
		if not act.text.get(key) is String or act.text[key].is_empty():
			return false
	if not act.text.get("events") is Dictionary:
		return false
	for id in ["met_squirrel", "smelled_acorn", "took_acorn", "left_acorn", "act2_done"]:
		if not id in events or not act.text.events.get(id) is String or act.text.events[id].is_empty():
			return false
	if not act.get("choices") is Array or act.choices.size() != 2:
		return false
	var ids := []
	for option in act.choices:
		if not option is Dictionary or not option.get("id") in ["take", "leave"] or option.id in ids:
			return false
		ids.append(option.id)
		var take: bool = option.id == "take"
		if not option.get("text") is String or option.text.is_empty() or not WorldData.number(option.get("food_count_delta"), 1 if take else 0, 1 if take else 0):
			return false
		if not option.get("left_acorn_for_squirrel") is bool or option.left_acorn_for_squirrel != not take:
			return false
		if option.get("event_id") != ("took_acorn" if take else "left_acorn") or not option.event_id in events:
			return false
		if option.get("reaction") != ("smooth_soil" if take else "thanks"):
			return false
		if not take and not data.dialogue.has(option.get("dialogue_id")):
			return false
	for line in data.dialogue.values():
		if not line is Dictionary or not line.get("text") is String or line.text.is_empty() or not line.get("speaker") is String:
			return false
		if line.has("hold_seconds") and not WorldData.number(line.hold_seconds, 1, 15):
			return false
	if not data.scents.get("sources") is Array:
		return false
	found = 0
	for source in data.scents.sources:
		if not source is Dictionary or not source.get("source_id") is String or not source.get("acts") is Array:
			return false
		for act_id in source.acts:
			if not WorldData.number(act_id, 1, 5) or act_id is bool or float(act_id) != floorf(act_id):
				return false
		if source.get("id") == act.get("scent_id"):
			found += 1
			if source.get("source_id") != act.acorn_id or source.get("range_key") != "acorn_scent_radius" or source.acts.size() != 1 or int(source.acts[0]) != 2:
				return false
			if not Act1Data.valid_path(source.get("path"), bounds) or source.path[0] != acorn_position:
				return false
			if not source.get("color") is String or not Color.html_is_valid(source.color) or not WorldData.number(source.get("width"), 1, 6):
				return false
	return found == 1 and WorldData.validate_tuning(tuning)
