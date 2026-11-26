extends SceneTree
var failures: Array[String] = []
var assertions := 0
func _initialize() -> void:
	call_deferred("_run")
func check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)
		push_error(message)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	FileAccess.open("res://build/.gdignore",FileAccess.WRITE).close()
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/prologue"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://prologue-verification"))
	var entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.force_prologue=true
	entry.prologue_state_path="user://prologue-verification/viewed.cfg"
	root.add_child(entry)
	current_scene=entry
	var prologue=entry.prologue
	prologue.playing=false
	prologue.persist_viewed=false
	var identity=entry.art.get_instance_id()
	var rect=entry.art.get_rect()
	check(prologue.TOTAL==47.0,"47-second duration")
	check(entry.enter.disabled,"Entrance blocked during prologue")
	entry._enter()
	check(entry.hit_count==0,"Keyboard cannot bypass prologue")
	var moments=[4.7,11.2,18.0,25.1,32.5,39.1,44.8,6.7,13.6,20.9,27.7,35.8,41.7,46.7]
	for i in moments.size():
		prologue.seek(moments[i])
		await process_frame
		await RenderingServer.frame_post_draw
		var filename="act-%02d"%(i+1) if i<7 else "transition-%02d"%(i-6)
		check(root.get_texture().get_image().save_png("res://build/prologue/"+filename+".png")==OK,"Capture "+filename)
		check(prologue._stage.scale.x==prologue._stage.scale.y,"Uniform stage scaling")
	check(prologue.leaf_point(19).x<prologue.leaf_point(15).x,"Leaf moves left against positive river advection")
	for size in [Vector2i(1600,720),Vector2i(1024,768),Vector2i(1280,720)]:
		root.size=size
		await process_frame
		prologue.seek(46.99)
		check(prologue._stage.scale.x==prologue._stage.scale.y,"Aspect ratio preserves circles")
	root.size=Vector2i(1280,720)
	await process_frame
	check(entry.art.get_instance_id()==identity,"Same real star chart instance")
	check(entry.art.get_rect()==rect,"No final star chart resize or displacement")
	prologue.seek(1)
	prologue.advance()
	check(prologue.elapsed==7,"Tap advances one act")
	prologue.advance()
	check(prologue.elapsed==7,"Tap bounce protection")
	prologue.persist_viewed=true
	prologue.finish(false)
	check(not entry.enter.disabled and entry.art.modulate.a==1,"Handoff enables original entrance")
	check(load("res://scripts/ui/life_prologue.gd").has_viewed("user://prologue-verification/viewed.cfg"),"Viewed state persisted")
	await process_frame
	var next=load("res://scenes/world_entrance.tscn").instantiate()
	next.prologue_state_path="user://prologue-verification/viewed.cfg"
	root.add_child(next)
	check(next.prologue==null,"Subsequent launch skips prologue")
	next.queue_free()
	await process_frame
	var skipped=load("res://scenes/world_entrance.tscn").instantiate()
	skipped.force_prologue=true
	skipped.prologue_state_path="user://prologue-verification/skipped.cfg"
	root.add_child(skipped)
	var p=skipped.prologue
	p.playing=false
	p.seek(0)
	check(p._sprites.figure.modulate.a==0 and p._sprites.leaf.modulate.a==0,"Initial blank page hides illustrations")
	p.seek(1)
	var touch:=InputEventScreenTouch.new()
	touch.position=Vector2(100,500)
	touch.pressed=true
	root.push_input(touch)
	await process_frame
	check(p.elapsed==7,"Viewport touch input advances act")
	p._skip.pressed.emit()
	check(load("res://scripts/ui/life_prologue.gd").has_viewed(skipped.prologue_state_path),"Skip button persists viewed flag")
	check(not skipped.enter.disabled,"Skip hands control to original entrance")
	await process_frame
	skipped.queue_free()
	await process_frame
	if failures.is_empty():
		print("PROLOGUE_TEST PASS assertions=%d"%assertions)
		quit(0)
	else:
		quit(1)
