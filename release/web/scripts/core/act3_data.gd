class_name Act3Data
extends RefCounted

static func load_all() -> Dictionary:
	var shared := Act1Data.load_all()
	shared.act = WorldData.read_json("res://data/acts/act3.json")
	return shared

static func default_progress() -> Dictionary:
	return {"vole_caught": false, "hare_choice_done": false, "hare_choice": "", "hare_dialogue_done": false}

static func valid_progress(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 4:
		return false
	for key in ["vole_caught", "hare_choice_done", "hare_dialogue_done"]:
		if not value.get(key) is bool:
			return false
	if not value.get("hare_choice") is String:
		return false
	if not value.hare_choice_done:
		return value.hare_choice == "" and not value.hare_dialogue_done
	return value.hare_choice in ["listen", "skip"] and (value.hare_choice != "skip" or value.hare_dialogue_done)

static func hole_position(data: Dictionary, tuning: Dictionary, guided: bool) -> Vector2:
	var variant: Dictionary = data.hole_variants["guided" if guided else "unguided"]
	var offset: Array = tuning[variant.offset_key]
	return Vector2(data.hole_base_position[0] + offset[0], data.hole_base_position[1] + offset[1])

static func definition(data: Dictionary, id: String) -> Dictionary:
	for item in data.interactables.objects:
		if item.id == id:
			return item.duplicate(true)
	return {}

static func scent_path(act: Dictionary, tuning: Dictionary, guided: bool) -> Array:
	var path: Array = act.hole_paths["guided" if guided else "unguided"].duplicate(true)
	var origin := hole_position(act, tuning, guided)
	path[0] = [origin.x, origin.y]
	return path

static func validate(data: Dictionary, tuning: Dictionary, bounds: Vector2, events: Array) -> bool:
	for key in ["act", "interactables", "scents", "dialogue"]:
		if not data.get(key) is Dictionary:
			return false
	if not WorldData.validate_tuning(tuning):
		return false
	var act: Dictionary = data.act
	for key in ["hare_position", "hole_base_position", "region_center"]:
		if not WorldData.point(act.get(key), bounds):
			return false
	if act.get("hare_id") != "creek_hare" or act.get("hole_id") != "creek_vole" or act.get("scent_id") != "vole_scent" or not WorldData.number(act.get("next_act"), 4, 4):
		return false
	if not act.get("hole_variants") is Dictionary or act.hole_variants.size() != 2 or not act.get("hole_paths") is Dictionary:
		return false
	for name in ["guided", "unguided"]:
		var variant: Variant = act.hole_variants.get(name)
		if not variant is Dictionary or variant.size() != 3:
			return false
		if variant.get("offset_key") != name + "_offset" or variant.get("range_key") != name + "_scent_radius" or variant.get("strength_key") != name + "_scent_strength":
			return false
		var point := hole_position(act, tuning.act3, name == "guided")
		if not WorldData.point([point.x, point.y], bounds) or not Act1Data.valid_path(act.hole_paths.get(name), bounds):
			return false
		if not Act1Data.valid_path(scent_path(act, tuning.act3, name == "guided"), bounds):
			return false
	if not Act1Data.valid_path(act.get("approach_path"), bounds) or act.approach_path[-1] != act.hare_position:
		return false
	if act.get("hunt") != {"wait_key": "wait_seconds", "window_key": "pounce_window_seconds", "satiety_key": "vole_satiety_gain"}:
		return false
	if not data.dialogue.has(act.get("dialogue_id")):
		return false
	if not act.get("text") is Dictionary or not act.text.get("events") is Dictionary:
		return false
	for key in ["entry_hint", "continuation", "wait_prompt", "pounce_prompt", "waiting_hint", "miss_hint", "caught_hint"]:
		if not act.text.get(key) is String or act.text[key].is_empty():
			return false
	for id in ["met_hare", "smelled_vole", "caught_vole", "talked_to_hare", "act3_done"]:
		if not id in events or not act.text.events.get(id) is String or act.text.events[id].is_empty():
			return false
	if not act.get("choices") is Array or act.choices.size() != 2:
		return false
	var seen := {}
	for choice in act.choices:
		if not choice is Dictionary or not choice.get("id") in ["listen", "skip"] or seen.has(choice.id):
			return false
		seen[choice.id] = true
		if not choice.get("text") is String or choice.text.is_empty() or not choice.get("talked_to_hare") is bool or choice.talked_to_hare != (choice.id == "listen"):
			return false
		if choice.id == "listen" and (choice.get("event_id") != "talked_to_hare" or choice.get("dialogue_id") != act.dialogue_id):
			return false
		if choice.id == "skip" and (choice.has("event_id") or choice.has("dialogue_id")):
			return false
	seen.clear()
	for item in data.interactables.get("objects", []):
		if not item is Dictionary or not item.get("id") is String or seen.has(item.id):
			return false
		seen[item.id] = true
		if item.id not in [act.hole_id, act.hare_id]:
			continue
		if not WorldData.point(item.get("position"), bounds) or not WorldData.number(item.get("trigger_radius"), 40, 160) or not WorldData.number(item.get("quantity"), 1, 1):
			return false
		if not item.get("prompt") is String or item.prompt.is_empty() or not item.get("result_event_id") in events:
			return false
		if item.get("type") != ("vole_hole" if item.id == act.hole_id else "hare") or item.result_event_id != ("caught_vole" if item.id == act.hole_id else "talked_to_hare"):
			return false
		if item.position != (act.hole_base_position if item.id == act.hole_id else act.hare_position):
			return false
	if not seen.has(act.hole_id) or not seen.has(act.hare_id):
		return false
	var found := 0
	for source in data.scents.sources:
		if source.id != act.scent_id:
			continue
		found += 1
		if source.source_id != act.hole_id or source.acts.size() != 1 or int(source.acts[0]) != 3 or source.path != act.hole_paths.guided:
			return false
	return found == 1
