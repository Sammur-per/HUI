extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	root.size = Vector2i(1600,720)
	root.content_scale_size = Vector2i(1280,720)
	var state = root.get_node("WorldState")
	root.get_node("ProfileService").configure(state, "user://visual-review/profile.json")
	root.get_node("SaveService").configure(state, "user://visual-review/save.json")
	root.get_node("ProfileService").load_profile()
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/art-title.png")
	current_scene.pages["world"].open_catalog()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/art-catalog.png")
	quit()
