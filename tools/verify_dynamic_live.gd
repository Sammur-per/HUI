extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build/deepseek-live-result.json"))
	if not real is Dictionary or not real.get("ok",false):push_error("Run real world generation before this paid live test");quit(1);return
	var engine := root.get_node("WorldEngine")
	engine.storage_dir = "user://m3-live-%d" % Time.get_ticks_usec()
	root.get_node("ProfileService").configure(root.get_node("WorldState"),"user://m3-live-profile-%d.json" % Time.get_ticks_usec())
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app);current_scene = app
	await process_frame
	app._enter_generated(real.spec)
	var forest: Node = app.game
	forest.session.advance(20)
	for entity in forest.session.spec.entities:
		if entity.type == "berry":
			forest.player.position = forest.session.entity_position(entity)
			if not forest.perform(entity.id,"forage"):push_error("Forage failed");quit(1);return
	var diagnostic := FileAccess.open("res://build/m3-live-context.json",FileAccess.WRITE)
	diagnostic.store_string(JSON.stringify({"spec":forest.session.spec,"experience":forest.session.context()}));diagnostic.close()
	if "--replay" in OS.get_cmdline_user_args():
		forest.session.ai_attempts = 3
		var recorded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build/m3-live-event.json"))
		if not forest.session.accept_event(recorded.event):push_error("Recorded event rejected");quit(1);return
		forest._dynamic.last_result = recorded
		forest._present_event(recorded.event)
	else:
		forest._dynamic.request_next()
		for index in 550:
			if not forest._dynamic.busy:break
			await create_timer(0.2).timeout
	var response: Dictionary = forest._dynamic.last_result
	if not response.get("ok",false) or forest.session.pending_event().is_empty():
		push_error("Real follow-up failed: "+str(response.get("error_code",response.get("error","timeout"))));quit(1);return
	var event: Dictionary = forest.session.pending_event()
	if event.provenance.source != "ai":push_error("Real provenance required");quit(1);return
	var result_file := FileAccess.open("res://build/m3-live-event.json",FileAccess.WRITE)
	result_file.store_string(JSON.stringify(response,"  "));result_file.close()
	await process_frame
	await RenderingServer.frame_post_draw
	if not Rect2(Vector2.ZERO,root.size).encloses(forest._event_paper.get_global_rect()):push_error("Event paper outside screen");quit(1);return
	root.get_texture().get_image().save_png("res://build/m3-event-pending.png")
	# Click the formal event choice button rather than editing the state directly.
	var column: Node = forest._event_paper.get_child(0).get_child(0)
	column.get_child(3).pressed.emit()
	await create_timer(1.5).timeout
	if not forest.session.pending_event().is_empty():push_error("Choice was not applied");quit(1);return
	if forest.session.event_history[0].choice != event.choices[0].id:push_error("Choice record mismatch");quit(1);return
	var restored: HUIWorldSession = engine.load_session(real.spec)
	if restored == null or restored.event_history != forest.session.event_history:push_error("Dynamic choice not persisted");quit(1);return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/m3-event-resolved.png")
	if "--environment" in OS.get_cmdline_user_args():
		forest.session.ai_attempts = 3
		var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/experience_registry.json"))
		var wind: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_event.json"))
		wind.id = "local_wind_verification"
		wind.beat = "wind_moves"
		wind.title = registry.beats.wind_moves.title
		wind.message = registry.beats.wind_moves.message
		wind.environment = {"weather":"breeze","light":"dusk"}
		if not forest.session.accept_event(wind):push_error("Local environmental event rejected");quit(1);return
		forest._present_event(wind)
		forest._choose_event(wind.id,"continue")
		for index in 6:forest.session.advance(30)
		await create_timer(2.0).timeout
		if forest._environment().light != "dusk" or forest._wind_leaves[0].modulate.a < 0.1:push_error("Environment simulation not visible");quit(1);return
		if forest._visuals[wind.npc.entity].mode != "idle":push_error("Squirrel behavior did not change");quit(1);return
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/m3-environment-dusk.png")
		print("DYNAMIC_ENVIRONMENT PASS simulated_clock=true leaves=",forest._wind_leaves.size())
	for goal in forest.session.spec.objectives:
		while forest.session.count_for(goal.target,goal.action) < int(goal.count):
			for entity in forest.session.spec.entities:
				if entity.id == goal.target:forest.player.position = forest.session.entity_position(entity)
			if not forest.perform(goal.target,goal.action):push_error("Original goal broken");quit(1);return
	for entity in forest.session.spec.entities:
		if entity.id == forest.session.spec["return"].entity:forest.player.position = forest.session.entity_position(entity)
	forest._finish()
	await create_timer(3.0).timeout
	app._ritual._on_journal()
	await create_timer(0.5).timeout
	app._open_journal_reader(0)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/m3-journal-reader.png")
	var journal: Dictionary = root.get_node("ProfileService").data.journals[0]
	if event.choices[0].label not in journal.body:push_error("Actual dynamic choice missing from journal");quit(1);return
	print("DYNAMIC_REPLAY PASS model=" if "--replay" in OS.get_cmdline_user_args() else "DYNAMIC_LIVE PASS model=",event.provenance.model," cached=",response.get("cached",false)," usage=",JSON.stringify(response.get("usage",[])))
	quit()
