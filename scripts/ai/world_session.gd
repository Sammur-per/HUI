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
const VERSION := 2
var completed := false
var elapsed_seconds := 0.0
var visits: Array = []
var action_times: Array = []
var event_history: Array = []
var ai_attempts := 0
var last_ai_at := -30.0

func configure(value: Dictionary) -> bool:
	var checked := WorldSpec.validate(value)
	if not checked.ok or not checked.spec.has("provenance"):return false
	spec = checked.spec
	resources = spec.resources.duplicate(true)
	var anchors: Dictionary = WorldSpec.contract().templates[spec.template].anchors
	for region in spec.regions:
		var coordinate: Array = anchors[region.anchor]
		_points[region.id] = Vector2(coordinate[0],coordinate[1])
	var point: Array = anchors[spec.environment.spawn]
	position = Vector2(point[0] + 55, point[1])
	session_id = "journey_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	for region in spec.regions:
		if region.anchor == spec.environment.spawn:record_visit(region.id)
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
		actions.append({"target":target, "action":action})
		action_times.append(elapsed_seconds)
		record_visit(entity.region)
		_rebuild_energy()
		for knowledge in spec.knowledge:
			if knowledge.target == target and not knowledge.fact_id in facts:facts.append(knowledge.fact_id)
		return true
	return false

func advance(delta: float) -> void:
	if not is_finite(delta) or delta < 0 or delta > 30:return
	elapsed_seconds = minf(elapsed_seconds + delta,2592000.0)
	for region in spec.regions:
		if position.distance_to(_points[region.id]) <= 95.0:record_visit(region.id)

func record_visit(region: String) -> void:
	for visit in visits:
		if visit.region == region:return
	if _points.has(region):visits.append({"region":region,"at":elapsed_seconds})

func pending_event() -> Dictionary:
	if not event_history.is_empty() and event_history[-1].choice == "":return event_history[-1].event
	return {}

func begin_ai_request() -> bool:
	if spec.provenance.source != "ai" or completed or goals_done() or not pending_event().is_empty():return false
	if ai_attempts >= 3 or elapsed_seconds < 12 or elapsed_seconds-last_ai_at < 30:return false
	ai_attempts += 1
	last_ai_at = elapsed_seconds
	return true

func accept_event(value: Dictionary) -> bool:
	var checked := HUIExperienceSpec.validate(value,spec)
	if not checked.ok or not value.has("provenance") or event_history.size() >= 3 or not pending_event().is_empty() or completed:return false
	for record in event_history:
		if record.event.id == value.id:return false
	event_history.append({"event":checked.event,"choice":""})
	return true

func choose_event(event_id: String, choice_id: String) -> bool:
	var event := pending_event()
	if event.is_empty() or event.id != event_id or completed:return false
	if choice_id != "__dismissed":
		var found := false
		for choice in event.choices:
			if choice.id == choice_id:found = true
		if not found:return false
	event_history[-1].choice = choice_id
	_rebuild_energy()
	return true

func _rebuild_energy() -> void:
	var total: float = spec.resources.energy
	for rule in spec.rules:total += count_for(rule.target,rule.action)*rule.energy_delta
	for record in event_history:
		for choice in record.event.choices:
			if record.choice == choice.id:total += choice.energy_delta
	resources.energy = clampf(total,0,100)

func context() -> Dictionary:
	var regions: Array = []
	for visit in visits:regions.append(visit.region)
	return {"session_id":session_id,"sequence":event_history.size(),"elapsed_seconds":elapsed_seconds,"actions":actions.duplicate(true),"visited_regions":regions,"events":event_history.duplicate(true)}

func snapshot() -> Dictionary:
	return {"version":VERSION,"spec":spec,"session_id":session_id,"actions":actions,"position":[position.x,position.y],"completed":completed,"elapsed_seconds":elapsed_seconds,"visits":visits,"action_times":action_times,"events":event_history,"ai_attempts":ai_attempts,"last_ai_at":last_ai_at}

static func restore(value: Variant) -> HUIWorldSession:
	if not value is Dictionary or not WorldData.number(value.get("version"),1,VERSION) or value.version != floorf(value.version):return null
	if not value.get("session_id") is String or not value.get("actions") is Array or not value.get("completed") is bool:return null
	if value.actions.size() > 256 or value.session_id.is_empty() or value.session_id.length() > 100:return null
	if not value.get("position") is Array or value.position.size() != 2:return null
	for coordinate in value.position:
		if not (coordinate is float or coordinate is int) or not is_finite(coordinate):return null
	var result := HUIWorldSession.new()
	if not value.get("spec") is Dictionary or not result.configure(value.spec):return null
	for event in value.actions:
		if not event is Dictionary or not event.get("target") is String or not event.get("action") is String:return null
		if not result.apply_action(event.target,event.action,false):return null
	if value.version == VERSION and not result._restore_experience(value):return null
	result.position = Vector2(value.position[0],value.position[1])
	if not Rect2(24,24,2512,1392).has_point(result.position):return null
	if value.completed and not result.goals_done():return null
	result.session_id = value.session_id
	result.completed = value.completed
	return result

func _restore_experience(value: Dictionary) -> bool:
	if not WorldData.number(value.get("elapsed_seconds"),0,2592000):return false
	if not WorldData.number(value.get("ai_attempts"),0,3) or value.ai_attempts != floorf(value.ai_attempts):return false
	if not WorldData.number(value.get("last_ai_at"),-30,value.elapsed_seconds):return false
	if not value.get("visits") is Array or value.visits.size() > spec.regions.size():return false
	if not value.get("action_times") is Array or value.action_times.size() != actions.size():return false
	if not value.get("events") is Array or value.events.size() > 3:return false
	var seen := {}
	for visit in value.visits:
		if not visit is Dictionary or not visit.get("region") is String or not _points.has(visit.region) or seen.has(visit.region):return false
		if not WorldData.number(visit.get("at"),0,value.elapsed_seconds):return false
		seen[visit.region] = true
	var previous := 0.0
	for at in value.action_times:
		if not WorldData.number(at,previous,value.elapsed_seconds):return false
		previous = float(at)
	for record in value.events:
		if not record is Dictionary or not record.get("event") is Dictionary or not record.get("choice") is String:return false
		if not accept_event(record.event):return false
		if record.choice != "" and not choose_event(record.event.id,record.choice):return false
	elapsed_seconds = value.elapsed_seconds
	visits = value.visits.duplicate(true)
	action_times = value.action_times.duplicate()
	ai_attempts = int(value.ai_attempts)
	last_ai_at = value.last_ai_at
	return true
