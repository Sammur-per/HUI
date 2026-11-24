extends SceneTree
func _initialize():
	call_deferred("_run")
func _run():
	root.size = Vector2i(1280,720)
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
	for page in ["world","create","codex","journal","profile"]:
		router.go(page)
		await create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/brand-" + page + ".png")
	shell.show_return("fox")
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/brand-return-motion.png")
	await create_timer(2.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/brand-return.png")
	print("BRAND_CAPTURE done isolated preview, no real progress or journal written")
	quit()
