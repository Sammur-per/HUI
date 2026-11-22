class_name FactsData
extends RefCounted

static func load_all() -> Dictionary:
	return WorldData.read_json("res://data/facts.json")

static func validate(data: Variant, events: Array) -> bool:
	if not data is Dictionary or data.size() != 1 or not data.get("facts") is Array or data.facts.is_empty():
		return false
	var ids := {}
	var pattern := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	for fact in data.facts:
		if not fact is Dictionary or fact.size() != 5:
			return false
		for key in ["id", "text", "trigger_event", "source"]:
			if not fact.get(key) is String or fact[key].strip_edges().is_empty():
				return false
		if pattern.search(fact.id) == null or ids.has(fact.id) or not fact.trigger_event in events or not fact.get("verified") is bool:
			return false
		if fact.verified and fact.source.strip_edges() == "待核对":
			return false
		ids[fact.id] = true
	return true

static func warnings(data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for fact in data.facts:
		if not fact.verified:
			result.append("WARN facts.json " + fact.id + "：未核对（" + fact.source + "）")
	return result
