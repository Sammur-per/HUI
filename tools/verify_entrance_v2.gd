extends SceneTree
var failures: Array[String] = []
var assertions := 0
func _initialize() -> void:
	call_deferred("_run")
func check(value: bool,message: String) -> void:
	assertions+=1
	if not value:
		failures.append(message)
		push_error(message)
func capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/entrance-v2/"+filename+".png")==OK,"Capture "+filename)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/entrance-v2"))
	FileAccess.open("res://build/.gdignore",FileAccess.WRITE).close()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://entrance-v2"))
	var config:=ConfigFile.new()
	config.set_value("prologue","viewed",true)
	config.save("user://entrance-v2/viewed.cfg")
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	var entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.prologue_state_path="user://entrance-v2/viewed.cfg"
	root.add_child(entry)
	current_scene=entry
	var disc=entry.star
	disc.playing=false
	var texture_id=disc.canvas.get_node("PaperBackground").texture.get_instance_id()
	var centre=entry.enter.get_rect().get_center()
	check(disc.rings.size()==3,"Three independent rotating nodes")
	check(disc.pigments.size()==6,"Six independent partial colour groups")
	check(disc.local_motions.size()==3,"Three local motions in rotating frames")
	check(disc.layout.objects.size()==48,"48 source object contours owned intact")
	for item in disc.layout.objects:
		var band=disc.layout.safe_bands[item.ring]
		check(float(item.radial_min)>=float(band[0])+2 and float(item.radial_max)<=float(band[1])-2,"Radial isolation "+item.id)
	for t in [0,15,30,60,90,150,180]:
		disc.seek(float(t))
		for i in 3:
			check(is_equal_approx(disc.rings[i].rotation,fposmod(float(t)*TAU/disc.PERIODS[i]*disc.DIRECTIONS[i],TAU)),"True ring phase at %d"%t)
		check(entry.enter.get_rect().get_center()==centre,"Fixed center")
		check(disc.canvas.get_node("PaperBackground").texture.get_instance_id()==texture_id,"Static paper texture reused")
		await capture("angle-%03d"%t)
	for resolution in [Vector2i(1280,720),Vector2i(1440,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size=resolution
		await process_frame
		check(disc.canvas.scale.x==disc.canvas.scale.y,"Uniform scaling "+str(resolution))
		await capture("aspect-%dx%d"%[resolution.x,resolution.y])
	entry.queue_free()
	await process_frame
	root.size=Vector2i(1280,720)
	await process_frame
	entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.force_prologue=true
	entry.prologue_state_path="user://entrance-v2/viewed.cfg"
	root.add_child(entry)
	current_scene=entry
	var prologue=entry.prologue
	prologue.playing=false
	prologue.persist_viewed=false
	entry.star.playing=false
	var identity=entry.art.get_instance_id()
	for t in [41.7,44.8,46.8]:
		prologue.seek(t)
		await capture("handoff-%03d"%int(t*10))
	var phase: float=entry.star.clock
	prologue.finish(false)
	await process_frame
	check(entry.art.get_instance_id()==identity,"Original dynamic disc survives handoff")
	check(is_equal_approx(entry.star.clock,phase),"Ring phases do not reset after prologue")
	check(not entry.enter.disabled,"Native entrance enabled")
	entry.enter.pressed.emit()
	entry._enter()
	check(entry.hit_count==1,"Click guard")
	await create_timer(2).timeout
	check(current_scene.scene_file_path=="res://scenes/app.tscn" and current_scene.pages["world"].catalog_open,"Existing latest navigation receives control")
	if failures.is_empty():
		print("ENTRANCE_V2 PASS assertions=%d samples=0,15,30,60,90,150,180 equivalent_angles=true"%assertions)
		quit(0)
	else:
		quit(1)
