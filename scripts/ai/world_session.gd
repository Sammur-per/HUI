class_name HUIWorldSession
extends RefCounted

var spec: Dictionary
var actions: Array = []
var uses: Dictionary = {}
var _points: Dictionary = {}
var resources: Dictionary
var facts: Array = []
var position := Vector2.ZERO
var session_id := ""
var completed := false

func configure(value: Dictionary) -> bool:
	var checked := WorldSpec.validate(value)
	if not checked.ok:return false
	spec = checked.spec
	resources = spec.resources.duplicate(true)
	var anchors: Dictionary = WorldSpec.contract().templates[spec.template].anchors
	for region in spec.regions:
		var coordinate: Array = anchors[region.anchor]
		_points[region.id] = Vector2(coordinate[0],coordinate[1])
	var point: Array = anchors[spec.environment.spawn]
	position = Vector2(point[0] + 55, point[1])
	session_id = "journey_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	return true

func entity_position(entity: Dictionary) -> Vector2:
	return _points.get(entity.region,Vector2.ZERO)

func count_for(target: String, action: String) -> int:
	return int(uses.get(target + ":" + action, 0))

func goals_done() -> bool:
	for goal in spec.objectives:
		if count_for(goal.target, goal.action) < int(goal.count):return false
	return true

func apply_action(target: String, action: String, check_distance := true) -> bool:
	if completed or actions.size() >= 256:return false
	var entity: Dictionary = {}
	for item in spec.entities:
		if item.id == target:entity = item
	if entity.is_empty() or (check_distance and position.distance_to(entity_position(entity)) > 100.0):return false
	for rule in spec.rules:
		if rule.target != target or rule.action != action:continue
		if count_for(target, action) >= int(rule.max_uses) or resources.food + rule.food_delta < 0:return false
		# Optional actions cannot consume food needed by unfinished goals.
		var needed := 0
		for goal in spec.objectives:
			for goal_rule in spec.rules:
				if goal_rule.target == goal.target and goal_rule.action == goal.action:
					var remaining := maxi(0, int(goal.count) - count_for(goal.target, goal.action) - (1 if goal.target == target and goal.action == action else 0))
					needed += remaining * maxi(0, -int(goal_rule.food_delta))
		if rule.food_delta < 0 and resources.food + rule.food_delta < needed:return false
		uses[target + ":" + action] = count_for(target, action) + 1
		resources.food += rule.food_delta
		resources.energy = clampf(resources.energy + rule.energy_delta, 0, 100)
		actions.append({"target":target, "action":action})
		for knowledge in spec.knowledge:
			if knowledge.target == target and not knowledge.fact_id in facts:facts.append(knowledge.fact_id)
		return true
	return false

func snapshot() -> Dictionary:
	return {"version":1,"spec":spec,"session_id":session_id,"actions":actions,"position":[position.x,position.y],"completed":completed}

static func restore(value: Variant) -> HUIWorldSession:
	if not value is Dictionary or value.get("version") != 1:return null
	if not value.get("session_id") is String or not value.get("actions") is Array or not value.get("completed") is bool:return null
	if value.actions.size() > 256 or value.session_id.length() > 100:return null
	if not value.get("position") is Array or value.position.size() != 2:return null
	for coordinate in value.position:
		if not (coordinate is float or coordinate is int) or not is_finite(coordinate):return null
	var result := HUIWorldSession.new()
	if not value.get("spec") is Dictionary or not result.configure(value.spec):return null
	for event in value.actions:
		if not event is Dictionary or not event.get("target") is String or not event.get("action") is String:return null
		if not result.apply_action(event.target,event.action,false):return null
	result.position = Vector2(value.position[0],value.position[1])
	if not Rect2(24,24,2512,1392).has_point(result.position):return null
	if value.completed and not result.goals_done():return null
	result.session_id = value.session_id
	result.completed = value.completed
	return result
