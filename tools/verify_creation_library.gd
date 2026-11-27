extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var engine := root.get_node("WorldEngine")
	engine.storage_dir = "user://creation-ui-%d" % Time.get_ticks_usec()
	var from_live: bool = "--live" in OS.get_cmdline_user_args()
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build/deepseek-live-result.json" if from_live else "res://data/world_engine/offline_fox.json"))
	if not value is Dictionary:push_error("Requested world fixture missing");quit(1);return
	var source: Dictionary = value.spec if from_live else value
	if not engine.keep_world(source):push_error("Creation not saved");quit(1);return
	engine.latest = source
	engine.message = "已保存到本机"
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app);current_scene = app
	await process_frame
	root.get_node("UIRouter").go("create")
	await create_timer(0.5).timeout
	var page: Node = app.pages["create"]
	var holder: Control = app._nav._buttons["create"].holder
	if app._nav._indicator.position.distance_to(holder.position+app._nav._column.position) > 1.0:push_error("Navigation indicator mismatch");quit(1);return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/m6-creation-library.png")
	var original := FileAccess.get_file_as_string(engine.path_for(source.id))
	page._edit_wish(source)
	if page._prompt.text.is_empty() or engine.generator.busy:push_error("Editing should prefill without online request");quit(1);return
	if FileAccess.get_file_as_string(engine.path_for(source.id)) != original:push_error("Editing overwrote original journey");quit(1);return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/m6-creation-edit.png")
	print("CREATION_LIBRARY PASS saved_before_play=true edit_preserves_original=true nav_indicator_aligned=true")
	quit()
