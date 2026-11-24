extends SceneTree

# HUI M7 · "万物之门" prototype asset builder
# Draws the signature incomplete ring and the inner light glow.
# Output is prototype art (procedural comp), NOT final production artwork.

const OUT := "res://assets/prototype/home_door/"

const PAPER := Color("#F1E6CE")
const MOSS := Color("#A4AD91")
const INK := Color("#314C4A")
const CLAY := Color("#B77D55")
const GOLD := Color("#D5A44C")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await _build_ring()
	await _build_light()
	print("DOOR_BUILD_DONE")
	quit(0)

func _render(drawer: Node2D, w: int, h: int, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	vp.add_child(drawer)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	var err := img.save_png(path)
	print("DOOR_ASSET ", path, " ", w, "x", h, " err=", err)
	vp.queue_free()
	await process_frame

class RingDrawer extends Node2D:
	const MOSS := Color("#A4AD91")
	const INK := Color("#314C4A")
	const CLAY := Color("#B77D55")
	const GOLD := Color("#D5A44C")

	var center := Vector2(512, 512)
	var radius := 372.0
	var bg := Color("#F1E6CE")

	func _blob(at: Vector2, rx: float, ry: float, color: Color, seed_value: int, steps := 26) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var pts := PackedVector2Array()
		for i in steps:
			var a := TAU * float(i) / float(steps)
			var wobble := 1.0 + 0.10 * sin(a * 3.0 + float(seed_value % 7)) + 0.06 * rng.randf()
			pts.append(at + Vector2(cos(a) * rx * wobble, sin(a) * ry * wobble))
		draw_colored_polygon(pts, color)

	func _draw_ring() -> void:
		var start := deg_to_rad(-18.0)
		var sweep := deg_to_rad(300.0)
		var steps := 520
		var rng := RandomNumberGenerator.new()
		rng.seed = 4211
		# water bleed under the ink
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var p0 := _point(start + sweep * t0, rng)
			var p1 := _point(start + sweep * t1, rng)
			draw_line(p0, p1, Color(CLAY, 0.05), 13.0, true)
		# main ink stroke, dry-brush variation and taper at both ends
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var p0 := _point(start + sweep * t0, rng)
			var p1 := _point(start + sweep * t1, rng)
			var taper := minf(1.0, minf(t0, 1.0 - t0) * 14.0 + 0.25)
			var width := lerpf(3.0, 6.6, rng.randf()) * taper
			var alpha := (0.52 + rng.randf() * 0.42) * taper
			if rng.randf() < 0.035:
				alpha *= 0.25
			draw_line(p0, p1, Color(INK, alpha), width, true)
		# a lighter second pass offset inward, like a second brush load
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var p0 := _point(start + sweep * t0, rng) * 0.985 + center * 0.015
			var p1 := _point(start + sweep * t1, rng) * 0.985 + center * 0.015
			if rng.randf() < 0.25:
				continue
			draw_line(p0, p1, Color(INK, 0.16), 1.4, true)
		# ink spatter near both ends
		for end_t in [0.0, 1.0]:
			var base := _point(start + sweep * end_t, rng)
			for j in 7:
				var off := Vector2(rng.randf_range(-26, 26), rng.randf_range(-26, 26))
				draw_circle(base + off, rng.randf_range(0.8, 2.6), Color(INK, rng.randf_range(0.12, 0.42)))

	func _point(angle: float, rng: RandomNumberGenerator) -> Vector2:
		var wobble := 1.0 + 0.016 * sin(angle * 3.0 + 1.1) + 0.010 * sin(angle * 7.0 + 0.5)
		var r := radius * wobble + rng.randf_range(-2.2, 2.2)
		return center + Vector2(cos(angle), sin(angle)) * r

	func _soft_blob(at: Vector2, rx: float, ry: float, color: Color, seed_value: int, layers := 3) -> void:
		# a few near-identical passes at very low alpha: soft edge, no visible rings
		for i in layers:
			var k := 1.0 + float(i - 1) * 0.03
			_blob(at, rx * k, ry * k, Color(color, color.a / float(layers)), seed_value + i * 7, 30)

	func _draw_landscape() -> void:
		# horizon: drawn as fading segments so it never reads as a rule
		for seg in 5:
			var f0 := float(seg) / 5.0
			var f1 := float(seg + 1) / 5.0
			var alpha := 0.26 * sin(PI * (f0 + 0.5 * (f1 - f0)))
			var pts := PackedVector2Array()
			for i in 11:
				var f := lerpf(f0, f1, float(i) / 10.0)
				pts.append(Vector2(286.0 + f * 452.0, 636.0 + sin(f * 3.4 + 0.5) * 6.0))
			draw_polyline(pts, Color(MOSS, alpha), 1.5, true)
		# left tree (near): canopy + shade + trunk + two branches
		_soft_blob(Vector2(392, 566), 56, 48, Color(MOSS, 0.34), 21, 3)
		_soft_blob(Vector2(378, 580), 36, 30, Color(MOSS, 0.16), 27, 2)
		draw_line(Vector2(392, 604), Vector2(392, 648), Color(INK, 0.38), 3.2, true)
		draw_line(Vector2(392, 620), Vector2(374, 610), Color(INK, 0.22), 1.6, true)
		draw_line(Vector2(392, 630), Vector2(410, 618), Color(INK, 0.22), 1.6, true)
		# right tree (further): smaller, lighter
		_soft_blob(Vector2(682, 584), 42, 36, Color(MOSS, 0.26), 31, 3)
		_soft_blob(Vector2(670, 594), 28, 24, Color(MOSS, 0.13), 37, 2)
		draw_line(Vector2(682, 614), Vector2(682, 650), Color(INK, 0.26), 2.4, true)
		# grass: sparse ticks, stronger near the front
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in 46:
			var x := rng.randf_range(280, 742)
			var y := rng.randf_range(648, 726)
			var h := rng.randf_range(4, 9)
			draw_line(Vector2(x, y), Vector2(x + rng.randf_range(-2.5, 2.5), y - h), Color(MOSS, rng.randf_range(0.18, 0.40)), 1.0, true)
		# one foreground ripple
		draw_arc(Vector2(556, 742), 92, PI * 1.12, PI * 1.88, 30, Color(MOSS, 0.24), 1.5, true)
		draw_arc(Vector2(556, 742), 52, PI * 1.20, PI * 1.80, 20, Color(MOSS, 0.16), 1.2, true)
		# the tiny fox: the only warm accent inside the door
		var at := Vector2(614, 686)
		_soft_blob(at, 24, 14, Color(CLAY, 0.92), 41, 2)
		_soft_blob(at + Vector2(-20, -11), 13.0, 11.5, Color(CLAY, 0.98), 42, 2)
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-29, -19), at + Vector2(-24, -34), at + Vector2(-16, -21)
		]), Color(CLAY, 0.82))
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-15, -22), at + Vector2(-9, -35), at + Vector2(-3, -21)
		]), Color(CLAY, 0.82))
		var tail := PackedVector2Array()
		for i in 10:
			var tt := float(i) / 9.0
			tail.append(at + Vector2(19 + tt * 21, -2 - sin(tt * 2.4) * 12))
		draw_polyline(tail, Color(CLAY, 0.62), 5.0, true)
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1024, 1024), bg)
		_draw_landscape()
		_draw_ring()

func _render_with_bg(w: int, h: int, bg: Color) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var drawer := RingDrawer.new()
	drawer.bg = bg
	vp.add_child(drawer)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return img

func _recover_alpha(over_paper: Image, over_black: Image, paper: Color) -> Image:
	# over = a*S + (1-a)*B  ->  a = 1 - (A-B)/(paper-black), S = (A-(1-a)*B)/a
	var w := over_paper.get_width()
	var h := over_paper.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var a_pix := over_paper.get_pixel(x, y)
			var b_pix := over_black.get_pixel(x, y)
			var weight := 0.0
			var alpha := 0.0
			var channels := [paper.r, paper.g, paper.b]
			var diffs := [a_pix.r - b_pix.r, a_pix.g - b_pix.g, a_pix.b - b_pix.b]
			for c in 3:
				var denom: float = channels[c]
				if denom < 0.05:
					continue
				alpha += (1.0 - diffs[c] / denom) * denom
				weight += denom
			if weight <= 0.0001:
				continue
			alpha = clampf(alpha / weight, 0.0, 1.0)
			if alpha <= 0.004:
				continue
			var color := Color(
				clampf((a_pix.r - (1.0 - alpha) * paper.r) / alpha, 0.0, 1.0),
				clampf((a_pix.g - (1.0 - alpha) * paper.g) / alpha, 0.0, 1.0),
				clampf((a_pix.b - (1.0 - alpha) * paper.b) / alpha, 0.0, 1.0),
				alpha)
			out.set_pixel(x, y, color)
	return out

func _build_light() -> void:
	# Generated directly in image space: per-pixel radial falloff, true alpha.
	var size := 512
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var c := Vector2(256, 256)
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / 250.0
			if d >= 1.0:
				continue
			var a := pow(1.0 - d, 2.2) * 0.40
			a *= 0.90 + 0.10 * sin(float(x) * 0.05) * cos(float(y) * 0.04)
			image.set_pixel(x, y, Color(0.84, 0.66, 0.30, a))
	var err := image.save_png(OUT + "door_inner_light_512.png")
	print("DOOR_ASSET ", OUT, "door_inner_light_512.png 512x512 err=", err)
func _build_ring() -> void:
	var over_paper: Image = await _render_with_bg(1024, 1024, PAPER)
	var over_black: Image = await _render_with_bg(1024, 1024, Color(0, 0, 0))
	var rgba := _recover_alpha(over_paper, over_black, PAPER)
	var err := rgba.save_png(OUT + "door_ring_ink_1024.png")
	print("DOOR_ASSET ", OUT, "door_ring_ink_1024.png 1024x1024 alpha_recovered=1 err=", err)
