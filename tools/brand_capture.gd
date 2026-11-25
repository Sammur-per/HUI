extends SceneTree
func _initialize():
	call_deferred("_run")
func _run():
	root.size = Vector2i(1600,720)
	root.content_scale_size = Vector2i(1280,720)
	var state = root.get_node("WorldState")
	var profile = root.get_node("ProfileService")
	var saves = root.get_node("SaveService")
	profile.configure(state, "user://brand-preview/profile.json")
	saves.configure(state, "user://brand-preview/save.json")
	var profile_script = load("res://scripts/core/profile_service.gd")
	profile_script.erase_family(profile.profile_path)
	profile_script.erase_family(saves.save_path)
	profile.load_profile()
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	var shell = current_scene
	var router = root.get_node("UIRouter")
	await create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/discovery-landing.png")
	var world = shell.pages["world"]
	world.open_catalog()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/discovery-library.png")
	world._open_search()
	world._set_category("物质篇")
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/discovery-search.png")
	world.back_to_landing()
	world.back_to_landing()
	root.size = Vector2i(1600,720)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/discovery-wide.png")
	shell._world_id = "fox"
	shell._start_new_journey()
	var deadline := Time.get_ticks_msec() + 12000
	while not is_instance_valid(shell.game) and Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
	shell.pause_game()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/flow-pause.png")
	print("FLOW_PANEL size=", shell._sheet._panel.size, " min=", shell._sheet._panel.get_combined_minimum_size(), " body=",shell._sheet._body.get_combined_minimum_size())
	shell._handle_game_back()
	await create_timer(0.4).timeout
	shell.pause_game()
	await create_timer(0.3).timeout
	shell._return_home()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/flow-saved-catalog.png")
	shell.show_return("fox")
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/brand-return-motion.png")
	await create_timer(2.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/brand-return.png")
	print("BRAND_CAPTURE done isolated preview, no real progress or journal written")
	quit()
