extends SceneTree

# M7 home prototype · capture + layout audit harness.
# Renders the prototype into exact-size SubViewports so portrait layouts can be
# verified without depending on the desktop window size.

const SCENE := "res://scenes/prototype/home_door.tscn"
const OUT := "res://docs/screenshots/home-door/"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await _shot("01-portrait-720x1280", 720, 1280)
	await _shot("02-portrait-tall-720x1560", 720, 1560)
	await _shot("03-landscape-1280x720", 1280, 720)
	await _shot("04-small-540x960", 540, 960)
	await _prepare_save()
	await _shot("05-portrait-with-save", 720, 1280)
	await _animation_frames()
	await _build_compare()
	print("DOOR_CAPTURE_DONE")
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
	var err := img.save_png(OUT + name + ".png")
	print("DOOR_SHOT ", name, " ", w, "x", h, " err=", err)
	_audit(scene, w, h)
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
			var min_size: Vector2 = node.get_minimum_size()
			if min_size.x > node.size.x + 1.0:
				clipped += 1
				print("  AUDIT clipped label: '", node.text.substr(0, 12), "' min=", min_size, " box=", node.size)
	var ring: Control = scene.get_node("RingLayer/Ring")
	var rr: Rect2 = ring.get_global_rect()
	var ring_ok: bool = rr.position.x >= -1.0 and rr.position.y >= -1.0 and rr.end.x <= float(w) + 1.0 and rr.end.y <= float(h) + 1.0
	print("  AUDIT ", w, "x", h, " buttons=", buttons, " too_small=", too_small, " outside=", outside, " clipped_labels=", clipped, " ring=", rr.size.round(), " ring_inside=", ring_ok, " tall_layout=", scene._tall)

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
	await _grab(vp, "06-anim-0-initial")
	scene._depart("start")
	var marks := [
		["07-anim-1-leaving", 0.18],
		["08-anim-2-opening", 0.20],
		["09-anim-3-zooming", 0.25],
		["10-anim-4-fading", 0.25],
		["11-anim-5-done", 0.32],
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
	drawer.old_shot = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://docs/screenshots/pr10-clear-before.png")))
	drawer.new_shot = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT + "03-landscape-1280x720.png")))
	var vp := _new_viewport(2630, 880)
	vp.add_child(drawer)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_SHOT compare err=", img.save_png(OUT + "12-compare-old-new.png"))
	vp.queue_free()
	await process_frame

class CompareDrawer extends Node2D:
	var old_shot: Texture2D
	var new_shot: Texture2D

	func _label(text: String, at: Vector2, size: int, color: Color) -> void:
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2630, 880), Color("#3A3F3B"))
		_label("HOME COMPARISON   left: current production home (M6)   right: M7 Door prototype", Vector2(30, 46), 26, Color("#EFE9DA"))
		draw_texture_rect(old_shot, Rect2(30, 70, 1280, 720), false)
		draw_texture_rect(new_shot, Rect2(1330, 70, 1280, 720), false)
		_label("CURRENT  app_shell home (cards + carousel)", Vector2(30, 822), 20, Color("#EFE9DA"))
		_label("PROTOTYPE  Door of All Things (ring + single CTA)", Vector2(1330, 822), 20, Color("#EFE9DA"))
