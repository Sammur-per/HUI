extends SceneTree
func _initialize() -> void:
 call_deferred("_run")
func _run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
 root.size=Vector2i(1600,720)
 root.content_scale_size=Vector2i(1280,720)
 var state=root.get_node("WorldState")
 root.get_node("ProfileService").configure(state,"user://current-integration/profile.json")
 root.get_node("SaveService").configure(state,"user://current-integration/save.json")
 root.get_node("ProfileService").load_profile()
 change_scene_to_file("res://scenes/world_entrance.tscn")
 await scene_changed
 await create_timer(0.6).timeout
 await RenderingServer.frame_post_draw
 if root.get_texture().get_image().save_png("res://build/current-entry.png")!=OK:
  quit(5)
  return
 var entry=current_scene
 entry.enter.pressed.emit()
 entry._enter()
 if entry.hit_count!=1:
  push_error("CURRENT_DOUBLE_CLICK_FAIL")
  quit(1)
  return
 await create_timer(2.5).timeout
 if current_scene.scene_file_path!="res://scenes/app.tscn" or not current_scene.pages["world"].catalog_open:
  push_error("CURRENT_NAVIGATION_FAIL")
  quit(2)
  return
 if not current_scene._nav.visible:
  quit(3)
  return
 var accents=JSON.parse_string(FileAccess.get_file_as_string("res://data/entrance_accents.json"))
 if accents.accents.size()!=6:
  quit(4)
  return
 await RenderingServer.frame_post_draw
 if root.get_texture().get_image().save_png("res://build/current-navigation.png")!=OK:
  quit(6)
  return
 current_scene.pages["world"].back_to_landing()
 await create_timer(0.4).timeout
 if current_scene.scene_file_path!="res://scenes/world_entrance.tscn":
  quit(7)
  return
 await create_timer(0.3).timeout
 print("CURRENT_ENTRY PASS six partial-colour masks; duplicate-click guard; latest navigation direct handoff")
 quit()
