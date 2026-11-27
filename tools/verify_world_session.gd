extends SceneTree
var failures: Array[String] = []
var assertions := 0
func _initialize() -> void:call_deferred("_run")
func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:failures.append(label);push_error(label)
func _run() -> void:
	var engine := root.get_node("WorldEngine")
	engine.storage_dir = "user://engine-test-%d" % Time.get_ticks_usec()
	root.get_node("ProfileService").configure(root.get_node("WorldState"),"user://engine-test-profile-%d.json" % Time.get_ticks_usec())
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_fox.json"))
	var session := HUIWorldSession.new()
	check(session.configure(source),"Session validates")
	check(engine.keep_world(source) and engine.library().size() == 1,"Unentered creation is kept locally")
	check(not session.apply_action("berries","forage"),"Distant interaction rejected")
	check(not session.apply_action("mother","share"),"Food cannot become negative")
	for goal in source.objectives:
		var entity: Dictionary = {}
		for item in source.entities:
			if item.id == goal.target:entity = item
		session.position = session.entity_position(entity)
		check(session.apply_action(goal.target,goal.action),"Real action " + goal.action)
	check(session.goals_done(),"Objectives complete from actions")
	check(engine.save_session(session),"Save generated journey")
	var restored: HUIWorldSession = engine.load_session(source)
	check(restored != null and restored.actions == session.actions and restored.position == session.position,"Resume preserves actual actions and position")
	check(engine.save_session(session),"Second checkpoint preserves backup")
	DirAccess.remove_absolute(engine.path_for(source.id))
	var recovered: HUIWorldSession = engine.load_session(source)
	check(recovered != null and recovered.actions == session.actions,"Missing primary recovers actual backup")
	check(engine.save_session(recovered),"Recovered backup can promote without removal")
	check(engine.finish(session),"Return persists journal and completed state")
	check(engine.finish(session),"Journal is idempotent")
	check(root.get_node("ProfileService").data.journals.size() == 1,"One factual journal")
	var future := FileAccess.open(engine.path_for(source.id),FileAccess.WRITE)
	future.store_string('{"version":6}');future.close()
	check(not engine.save_session(session),"Future save cannot be overwritten")
	check(not engine.keep_world(source),"Keeping creation cannot bypass future save protection")
	check(FileAccess.get_file_as_string(engine.path_for(source.id)) == '{"version":6}',"Future file unchanged")
	DirAccess.rename_absolute(engine.path_for(source.id),engine.path_for(source.id)+".bak.future")
	check(not engine.save_session(session) and engine.load_session(source) == null,"Future backup protects missing primary")
	print("ENGINE_SESSION_TEST %s assertions=%d" % ["PASS" if failures.is_empty() else "FAIL",assertions])
	quit(0 if failures.is_empty() else 1)
