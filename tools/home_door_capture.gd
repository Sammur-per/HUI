extends SceneTree

# M7 V2 · capture, adaptation audit and idle performance probe.
const SCENE := "res://scenes/prototype/home_door.tscn"
const OUT := "res://docs/screenshots/home-door-v2/"
const V1_PORTRAIT := "res://docs/screenshots/home-door/01-portrait-720x1280.png"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await _shot("01-portrait-720x1280", 720, 1280)
	await _detail_shot()
	await _shot("03-portrait-tall-720x1560", 720, 1560)
	await _shot("04-landscape-1280x720", 1280, 720)
	await _shot("05-small-540x960", 540, 960)
	await _prepare_save()
	await _shot("06-portrait-with-save", 720, 1280)
	await _animation_frames()
	await _build_compare()
	await _perf_probe()
	print("DOOR_V2_CAPTURE_DONE")
	quit(0)

func _new_viewport(w: int, h: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	return vp

func _shot(name: String, w: int, h: int) -> void:
	var vp := _new_viewport(w, h)
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	vp.add_child(scene)
	for i in 10:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_SHOT ", name, " ", w, "x", h, " err=", img.save_png(OUT + name + ".png"))
	_audit(scene, w, h)
	vp.queue_free()
	await process_frame

func _detail_shot() -> void:
	var vp := _new_viewport(1080, 1920)
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	vp.add_child(scene)
	for i in 12:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var door: Control = scene.get_node("RingLayer/Door")
	var rect: Rect2 = door.get_global_rect()
	var pad := 12.0
	var region := Rect2i(
		int(rect.position.x - pad), int(rect.position.y - pad),
		int(rect.size.x + pad * 2.0), int(rect.size.y + pad * 2.0))
	region = region.intersection(Rect2i(0, 0, 1080, 1920))
	var crop := img.get_region(region)
	crop.resize(region.size.x * 2, region.size.y * 2, Image.INTERPOLATE_CUBIC)
	print("DOOR_SHOT 02-detail-ring crop=", region, " err=", crop.save_png(OUT + "02-detail-ring.png"))
	vp.queue_free()
	await process_frame

func _prepare_save() -> void:
	var saves := root.get_node_or_null("SaveService")
	var state := root.get_node_or_null("WorldState")
	if saves == null or state == null:
		return
	saves.configure(state, "user://door_capture_save.json")
	state.reset()
	saves.new_game()
	state.change_act(2)
	saves.save_game()
	print("DOOR_CAPTURE save prepared ok=", saves.peek_save().ok)

func _audit(scene: Control, w: int, h: int) -> void:
	var buttons := 0
	var too_small := 0
	var outside := 0
	var clipped := 0
	for node in _walk(scene):
		if node is Button and node.visible:
			buttons += 1
			var rect: Rect2 = node.get_global_rect()
			if rect.size.y < 48.0 or rect.size.x < 44.0:
				too_small += 1
				print("  AUDIT small target: '", node.text, "' ", rect.size)
			if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > float(w) + 1.0 or rect.end.y > float(h) + 1.0:
				outside += 1
				print("  AUDIT outside: '", node.text, "' ", rect)
		elif node is Label and node.visible and node.text != "":
			if node.get_minimum_size().x > node.size.x + 1.0:
				clipped += 1
				print("  AUDIT clipped label: '", node.text.substr(0, 12), "'")
	var door: Control = scene.get_node("RingLayer/Door")
	var dr: Rect2 = door.get_global_rect()
	var ring_ok: bool = dr.position.x >= -1.0 and dr.position.y >= -1.0 and dr.end.x <= float(w) + 1.0 and dr.end.y <= float(h) + 1.0
	print("  AUDIT ", w, "x", h, " buttons=", buttons, " too_small=", too_small, " outside=", outside,
		" clipped_labels=", clipped, " door=", dr.size.round(), " door_inside=", ring_ok,
		" tall_layout=", scene._tall, " layers=", door.get_child_count())

func _walk(node: Node) -> Array:
	var out: Array = [node]
	for child in node.get_children():
		out.append_array(_walk(child))
	return out

func _animation_frames() -> void:
	var vp := _new_viewport(720, 1280)
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	vp.add_child(scene)
	for i in 10:
		await RenderingServer.frame_post_draw
	await _grab(vp, "07-anim-0-initial")
	scene._depart("start")
	var marks := [
		["08-anim-1-leaving", 0.18],
		["09-anim-2-opening", 0.20],
		["10-anim-3-zooming", 0.25],
		["11-anim-4-fading", 0.25],
		["12-anim-5-done", 0.32],
	]
	for mark in marks:
		await create_timer(mark[1]).timeout
		await _grab(vp, mark[0])
	vp.queue_free()
	await process_frame

func _grab(vp: SubViewport, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_SHOT ", name, " err=", img.save_png(OUT + name + ".png"))

func _build_compare() -> void:
	var drawer := CompareDrawer.new()
	drawer.v1 = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(V1_PORTRAIT)))
	drawer.v2 = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT + "01-portrait-720x1280.png")))
	var vp := _new_viewport(1920, 1420)
	vp.add_child(drawer)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_SHOT 13-compare-v1-v2 err=", img.save_png(OUT + "13-compare-v1-v2.png"))
	vp.queue_free()
	await process_frame

func _perf_probe() -> void:
	# idle animation cost with the scene running in the real window
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	root.add_child(scene)
	for i in 40:
		await process_frame
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in 240:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append(float(now - last) / 1000.0)
		last = now
	samples.sort()
	var total := 0.0
	for s in samples:
		total += s
	var avg := total / float(samples.size())
	print("DOOR_PERF frames=", samples.size(), " avg_ms=%.2f fps=%.1f p95_ms=%.2f max_ms=%.2f" % [
		avg, 1000.0 / maxf(0.001, avg), samples[int(samples.size() * 0.95)], samples[samples.size() - 1]])
	root.remove_child(scene)
	scene.queue_free()
	await process_frame

class CompareDrawer extends Node2D:
	var v1: Texture2D
	var v2: Texture2D

	func _label(text: String, at: Vector2, size: int, color: Color) -> void:
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1420), Color("#3A3F3B"))
		_label("V1 vs V2   left: V1 (single flat interior)   right: V2 (layered living storybook)", Vector2(30, 46), 26, Color("#EFE9DA"))
		var h := 1280.0
		var w := h * 0.5625
		draw_texture_rect(v1, Rect2(30, 70, w, h), false)
		draw_texture_rect(v2, Rect2(70 + w, 70, w, h), false)
		_label("V1", Vector2(30, 1374), 22, Color("#EFE9DA"))
		_label("V2", Vector2(70 + w, 1374), 22, Color("#EFE9DA"))
