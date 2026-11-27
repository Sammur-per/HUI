extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var engine := root.get_node("WorldEngine")
	engine.storage_dir = "user://engine-visual-%d" % Time.get_ticks_usec()
	root.get_node("ProfileService").configure(root.get_node("WorldState"),"user://engine-visual-profile-%d.json" % Time.get_ticks_usec())
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	current_scene = app
	await process_frame
	root.get_node("UIRouter").go("create")
	engine.latest = JSON.parse_string(FileAccess.get_file_as_string("res://build/deepseek-live-result.json")).spec if "--live" in OS.get_cmdline_user_args() else JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_fox.json"))
	engine.message = "DeepSeek 生成 · 校验通过" if engine.latest.provenance.source == "ai" else "离线示例 · 非实时生成"
	engine.generation_changed.emit()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/world-engine-create.png")
	app._enter_generated(engine.latest)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/world-engine-fox.png")
	var forest: Node = app.game
	print("RUNTIME_PROCESS ",forest.is_processing()," nearest=",forest._nearest," buttons=",forest._actions.get_child_count())
	if not Rect2(Vector2.ZERO,root.size).intersects(forest._actions.get_global_rect()):push_error("Interaction controls outside screen");quit(1);return
	var legacy_position: Vector2 = root.get_node("WorldState").get_player_position()
	var before: Vector2 = forest.player.position
	Input.action_press("move_right")
	await create_timer(0.35).timeout
	Input.action_release("move_right")
	print("ENGINE_MOVE distance=",forest.player.position.distance_to(before))
	if forest.player.position.distance_to(before) < 5.0:push_error("Movement did not advance");quit(1);return
	if root.get_node("WorldState").get_player_position() != legacy_position:push_error("Legacy journey modified");quit(1);return
	forest._elapsed = 181.0
	forest._process(0.0)
	print("ENGINE_INTERVAL_EVENT fires=",forest._fires.size())
	app.pause_game()
	await process_frame
	app._return_home()
	await process_frame
	if is_instance_valid(app.game):push_error("Generated save-return failed");quit(1);return
	app._enter_generated(engine.latest)
	forest = app.game
	print("ENGINE_PAUSE_SAVE_RESUME PASS")
	for goal in forest.session.spec.objectives:
		for entity in forest.session.spec.entities:
			if entity.id == goal.target:forest.player.position = forest.session.entity_position(entity)
		await physics_frame
		if not forest.perform(goal.target,goal.action):push_error("Visual action failed");quit(1);return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/world-engine-goals.png")
	for entity in forest.session.spec.entities:
		if entity.id == forest.session.spec["return"].entity:forest.player.position = forest.session.entity_position(entity)
	forest._finish()
	await create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/world-engine-return.png")
	app._ritual._on_journal()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/world-engine-journal.png")
	if root.get_node("ProfileService").data.journals.size() != 1:push_error("Journal not persisted");quit(1);return
	app._enter_generated(engine.latest,true)
	if not is_instance_valid(app.game) or app.game.session.completed or app.game.session.actions.size() != 0:push_error("Replay failed");quit(1);return
	if root.get_node("ProfileService").data.journals.size() != 1:push_error("Replay lost journal");quit(1);return
	app._return_home()
	print("ENGINE_REPLAY_KEEP_JOURNAL PASS")
	print("ENGINE_VISUAL complete app/create/generated/actions/return/journal/replay")
	quit()
