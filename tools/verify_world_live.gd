extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var engine := root.get_node("WorldEngine")
	engine.storage_dir = "user://live-library-%d" % Time.get_ticks_usec()
	await engine.generate("我想成为一只秋日森林中的小狐狸，找到食物，观察松鼠，把食物带回母亲身边。")
	var ok: bool = not engine.latest.is_empty() and engine.latest.get("provenance",{}).get("source","") == "ai"
	if ok:
		var saved: HUIWorldSession = engine.read_session(engine.path_for(engine.latest.id))
		ok = saved != null and saved.actions.is_empty() and engine.library().size() == 1
		engine.latest.clear()
		ok = ok and engine.library().size() == 1
	print("ENGINE_LIVE_HTTP ","PASS" if ok else "FAIL"," library_saved_without_entering=",ok," status=",engine.message)
	quit(0 if ok else 1)
