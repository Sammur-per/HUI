extends SceneTree

# M7 V3 · preview harness.
# Loads the existing prototype scene and swaps only its texture references to the
# V3 layers, so the artwork can be judged in the real page without touching the
# scene file, the V2 assets or the production home.

const SCENE := "res://scenes/prototype/home_door.tscn"
const V3 := "res://assets/prototype/home_door/v3/"
const OUT := "res://docs/screenshots/home-door-v3/"
const V2_REF := "res://docs/screenshots/home-door-v2/01-portrait-720x1280.png"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await _shot("01-portrait-720x1280", 720, 1280, true)
	await _shot("02-landscape-1280x720", 1280, 720, true)
	await _detail("03-detail-ring")
	await _shot("04-portrait-v2-for-compare", 720, 1280, false)
	await _compare()
	print("DOOR_V3_PREVIEW_DONE")
	quit(0)

func _swap(scene: Node) -> void:
	var door: Node = scene.get_node("RingLayer/Door")
	var map := {
		"Far": "far", "Mist": "mist", "Mid": "mid",
		"Canopy": "canopy", "Near": "near", "Fore": "fore", "Ring": "ring",
	}
	for node_name in map:
		var node: TextureRect = door.get_node(node_name)
		var path: String = V3 + "door_v3_%s_1024.png" % map[node_name]
		var tex: Texture2D = load(path)
		if tex == null:
			print("DOOR_V3 MISSING ", path)
			continue
		node.texture = tex

func _shot(name: String, w: int, h: int, use_v3: bool) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	vp.add_child(scene)
	if use_v3:
		_swap(scene)
	for i in 10:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_V3_SHOT ", name, " err=", img.save_png(OUT + name + ".png"))
	var door: Control = scene.get_node("RingLayer/Door")
	print("  audit ", w, "x", h, " door=", door.get_global_rect().size.round(),
		" layers=", door.get_child_count(), " tall=", scene._tall)
	vp.queue_free()
	await process_frame

func _detail(name: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var scene: Control = load(SCENE).instantiate()
	scene.handoff = false
	vp.add_child(scene)
	_swap(scene)
	for i in 12:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var door: Control = scene.get_node("RingLayer/Door")
	var rect := door.get_global_rect()
	var region := Rect2i(int(rect.position.x - 12), int(rect.position.y - 12),
		int(rect.size.x + 24), int(rect.size.y + 24)).intersection(Rect2i(0, 0, 1080, 1920))
	var crop := img.get_region(region)
	crop.resize(region.size.x * 2, region.size.y * 2, Image.INTERPOLATE_CUBIC)
	print("DOOR_V3_SHOT ", name, " region=", region, " err=", crop.save_png(OUT + name + ".png"))
	vp.queue_free()
	await process_frame

func _compare() -> void:
	var drawer := CompareDrawer.new()
	drawer.v2 = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(V2_REF)))
	drawer.v3 = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT + "01-portrait-720x1280.png")))
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1420)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	vp.add_child(drawer)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_V3_SHOT 05-compare-v2-v3 err=", img.save_png(OUT + "05-compare-v2-v3.png"))
	vp.queue_free()
	await process_frame

class CompareDrawer extends Node2D:
	var v2: Texture2D
	var v3: Texture2D

	func _label(text: String, at: Vector2, size: int, color: Color) -> void:
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1420), Color("#3A3F3B"))
		_label("V2 vs V3 (V3 is a procedural stroke study, not an AI illustration)",
			Vector2(30, 46), 26, Color("#EFE9DA"))
		var h := 1280.0
		var w := h * 0.5625
		draw_texture_rect(v2, Rect2(30, 70, w, h), false)
		draw_texture_rect(v3, Rect2(70 + w, 70, w, h), false)
		_label("V2  circle-cluster foliage", Vector2(30, 1374), 22, Color("#EFE9DA"))
		_label("V3  stroke-built foliage", Vector2(70 + w, 1374), 22, Color("#EFE9DA"))
