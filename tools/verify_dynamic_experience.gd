extends SceneTree
var failures: Array[String] = []
var assertions := 0
func _initialize() -> void:call_deferred("_run")
func check(ok: bool,label: String) -> void:
	assertions += 1
	if not ok:failures.append(label);push_error(label)
func _run() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_fox.json"))
	var event: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_event.json"))
	check(HUIExperienceSpec.validate(event,spec).ok,"Finite event accepted")
	check(typeof(WorldSpec.validate(spec).spec.schema_version) == TYPE_INT and typeof(HUIExperienceSpec.validate(event,spec).event.choices[0].energy_delta) == TYPE_INT,"Wire integer fields remain canonical")
	var bad := event.duplicate(true)
	bad.choices[0].energy_delta = 50
	check(not HUIExperienceSpec.validate(bad,spec).ok,"Unsafe effect rejected")
	bad = event.duplicate(true);bad.script = "bad()"
	check(not HUIExperienceSpec.validate(bad,spec).ok,"Code field rejected")
	bad = event.duplicate(true);bad.npc.behavior = "teleport"
	check(not HUIExperienceSpec.validate(bad,spec).ok,"Unknown behavior rejected")
	bad = event.duplicate(true);bad.message = "你已经喂饱了母亲。"
	check(not HUIExperienceSpec.validate(bad,spec).ok,"Invented player achievement rejected")
	var session := HUIWorldSession.new()
	session.configure(spec)
	check(not session.begin_ai_request(),"Offline session never sends AI")
	session.spec.provenance.source = "ai"
	check(not session.begin_ai_request(),"Initial cooldown enforced")
	session.advance(20)
	session.position = session.entity_position(spec.entities[1])
	check(session.apply_action("berries","forage"),"Actual action recorded")
	check(session.begin_ai_request(),"Event request permitted after real activity")
	check(not session.begin_ai_request(),"Repeated request blocked")
	var old_goals: Array = session.spec.objectives.duplicate(true)
	check(session.accept_event(event),"Event stored")
	check(not session.accept_event(event),"Duplicate event rejected")
	var restored := HUIWorldSession.restore(JSON.parse_string(JSON.stringify(session.snapshot())))
	check(restored != null and restored.pending_event().id == event.id,"Pending event survives disk roundtrip")
	var energy: float = restored.resources.energy
	check(not restored.choose_event(event.id,"invented"),"Unknown choice rejected")
	check(restored.choose_event(event.id,"listen"),"Choice recorded")
	check(not restored.choose_event(event.id,"listen"),"Choice cannot apply twice")
	check(restored.resources.energy == energy + 1 and restored.resources.food == 1,"Only whitelisted effect applied")
	check(restored.spec.objectives == old_goals and not restored.goals_done(),"Original goals retained")
	var roundtrip := HUIWorldSession.restore(JSON.parse_string(JSON.stringify(restored.snapshot())))
	check(roundtrip != null and roundtrip.event_history == restored.event_history and roundtrip.resources == restored.resources,"Resolved event restores deterministically")
	check(roundtrip.visits.size() == 2 and roundtrip.action_times.size() == 1,"Locations and action times persist")
	roundtrip.advance(30)
	check(roundtrip.begin_ai_request(),"Second event request allowed after cooldown")
	roundtrip.advance(30)
	check(roundtrip.begin_ai_request(),"Third event request allowed")
	roundtrip.advance(30)
	check(not roundtrip.begin_ai_request(),"Per-journey request limit survives restore")
	var legacy := {"version":1,"spec":spec,"session_id":"legacy_fox","actions":[],"position":[315,420],"completed":false}
	var migrated := HUIWorldSession.restore(legacy)
	check(migrated != null and migrated.actions.is_empty() and migrated.snapshot().version == 2,"v1 migrates without lost progress")
	bad = restored.snapshot();bad.version = 6
	check(HUIWorldSession.restore(bad) == null,"Future save rejected")
	print("DYNAMIC_TEST %s assertions=%d" % ["PASS" if failures.is_empty() else "FAIL",assertions])
	quit(0 if failures.is_empty() else 1)
