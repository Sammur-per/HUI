extends SceneTree

# HUI M7 V2 · "living storybook" ring landscape builder (quality pass 2).
# Layers are registered on one 1024 canvas so the scene can animate them with
# cheap transforms. The ink ring is drawn with the SAME code, seed and numbers as
# V1, so the stroke is unchanged; V2 only drops the old interior from it.

const OUT_WB := "res://asset_studio/生成/HUI-SHARED-ENV-0001/"
const OUT_PROTO := "res://assets/prototype/home_door/v2/"

const PAPER := Color("#F1E6CE")
const MOSS := Color("#A4AD91")
const INK := Color("#314C4A")
const CLAY := Color("#B77D55")
const GOLD := Color("#D5A44C")
const HAZE := Color("#FBF3E2")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_WB)
	DirAccess.make_dir_recursive_absolute(OUT_PROTO)
	for layer in ["far", "mist", "mid", "canopy", "near", "fore"]:
		await _build_layer(layer, true)
	await _build_layer("ring", false)
	await _build_composite()
	print("DOOR_V2_BUILD_DONE")
	quit(0)

func _render_image(layer: String, bg: Color) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var drawer := LayerDrawer.new()
	drawer.layer = layer
	drawer.bg = bg
	vp.add_child(drawer)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return img

func _recover_alpha(over_paper: Image, over_black: Image) -> Image:
	var out := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in 1024:
		for x in 1024:
			var a_pix := over_paper.get_pixel(x, y)
			var b_pix := over_black.get_pixel(x, y)
			var weight := 0.0
			var alpha := 0.0
			var channels := [PAPER.r, PAPER.g, PAPER.b]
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
			out.set_pixel(x, y, Color(
				clampf((a_pix.r - (1.0 - alpha) * PAPER.r) / alpha, 0.0, 1.0),
				clampf((a_pix.g - (1.0 - alpha) * PAPER.g) / alpha, 0.0, 1.0),
				clampf((a_pix.b - (1.0 - alpha) * PAPER.b) / alpha, 0.0, 1.0),
				alpha))
	return out

func _hash01(x: int, y: int, seed_value: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_value * 1442695040888963407) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0

func _grain(img: Image, strength: float, seed_value: int) -> void:
	# watercolour unevenness: modulate alpha with a stable fine noise
	for y in 1024:
		for x in 1024:
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var n := 0.80 + 0.40 * _hash01(x, y, seed_value)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(c.a * (1.0 - strength + strength * n), 0.0, 1.0)))

func _circular_mask(img: Image, vignette: bool) -> void:
	# wide, soft dissolve so the landscape never shows a hard circular edge; the
	# front layer also settles into the aperture (slightly deeper towards the rim)
	for y in 1024:
		for x in 1024:
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var d := Vector2(x, y).distance_to(Vector2(512, 512))
			var k := 1.0
			if d > 250.0:
				k = clampf((352.0 - d) / 102.0, 0.0, 1.0)
				k = k * k * (3.0 - 2.0 * k)
			if vignette and d > 252.0:
				var depth := clampf((d - 252.0) / 108.0, 0.0, 1.0)
				var tint := Color(c.r, c.g, c.b).lerp(INK, 0.16 * depth)
				img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, c.a * k))
				continue
			img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * k))

func _build_layer(layer: String, masked: bool) -> void:
	var over_paper: Image = await _render_image(layer, PAPER)
	var over_black: Image = await _render_image(layer, Color(0, 0, 0))
	var rgba := _recover_alpha(over_paper, over_black)
	if masked:
		_circular_mask(rgba, layer == "fore")
		_grain(rgba, 0.22, 900 + layer.length())
	var name := "door_v2_%s_1024.png" % layer
	var err := rgba.save_png(OUT_WB + name)
	var copy_err := rgba.save_png(OUT_PROTO + name)
	print("DOOR_V2 ", name, " wb_err=", err, " proto_err=", copy_err)

func _build_composite() -> void:
	var img: Image = await _render_image("composite", PAPER)
	var err := img.save_png(OUT_WB + "door_v2_composite_preview.png")
	img.save_png(OUT_PROTO + "door_v2_composite_preview.png")
	print("DOOR_V2 composite wb_err=", err)

class LayerDrawer extends Node2D:
	var layer := "far"
	var bg := Color("#F1E6CE")

	const CENTER := Vector2(512, 512)
	const RADIUS := 372.0
	const MOSS := Color("#A4AD91")
	const INK := Color("#314C4A")
	const CLAY := Color("#B77D55")
	const GOLD := Color("#D5A44C")
	const HAZE := Color("#FBF3E2")
	const CLEARING := Color("#EFDFBC")

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1024, 1024), bg)
		match layer:
			"far":
				_far()
			"mist":
				_mist()
			"mid":
				_mid()
			"canopy":
				_canopy()
			"near":
				_near()
			"fore":
				_fore()
			"ring":
				_ring()
			"composite":
				_far()
				_mist()
				_mid()
				_canopy()
				_near()
				_fore()
				_ring()

	# ---------------------------------------------------------------- helpers

	func _blob(at: Vector2, rx: float, ry: float, color: Color, seed_value: int, steps := 44) -> void:
		# organic silhouette: low-frequency lobes + fine jitter (never a clean circle)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var pts := PackedVector2Array()
		for i in steps:
			var a := TAU * float(i) / float(steps)
			var wobble := 1.0 \
				+ 0.14 * sin(a * 2.0 + float(seed_value % 11) * 0.7) \
				+ 0.09 * sin(a * 5.0 + float(seed_value % 7) * 1.3) \
				+ 0.05 * rng.randf()
			pts.append(at + Vector2(cos(a) * rx * wobble, sin(a) * ry * wobble))
		draw_colored_polygon(pts, color)

	func _soft_blob(at: Vector2, rx: float, ry: float, color: Color, seed_value: int, layers := 3) -> void:
		for i in layers:
			var k := 1.0 + float(i - 1) * 0.035
			var off := Vector2(float(i - 1) * 1.6, float(i - 1) * -1.2)
			_blob(at + off, rx * k, ry * k, Color(color, color.a / float(layers)), seed_value + i * 13)

	func _tapered(from: Vector2, to: Vector2, w_from: float, w_to: float, color: Color) -> void:
		var dir := (to - from).normalized()
		var n := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([
			from + n * w_from * 0.5, to + n * w_to * 0.5, to - n * w_to * 0.5, from - n * w_from * 0.5
		]), color)

	func _tree(base: Vector2, top: Vector2, base_w: float, top_w: float, bend: float) -> void:
		# slightly bent trunk, root flare, bark ticks
		var mid := base.lerp(top, 0.55) + Vector2(bend, 0)
		_tapered(base, mid, base_w, (base_w + top_w) * 0.55, Color(INK, 0.46))
		_tapered(mid, top, (base_w + top_w) * 0.55, top_w, Color(INK, 0.40))
		_tapered(base + Vector2(-base_w * 0.08, 0), base + Vector2(-base_w * 0.85, 3), base_w * 0.5, 1.0, Color(INK, 0.26))
		_tapered(base + Vector2(base_w * 0.08, 0), base + Vector2(base_w * 0.75, 3), base_w * 0.5, 1.0, Color(INK, 0.24))
		for i in 4:
			var f := 0.12 + float(i) * 0.18
			var p: Vector2 = base.lerp(mid, f)
			_stroke_local(p + Vector2(-base_w * 0.28, 0), p + Vector2(base_w * 0.26, -3), 1.0, Color(INK, 0.16))
		var branch_from := base.lerp(top, 0.60)
		_stroke_local(branch_from, branch_from + Vector2(22 * signf(bend + 0.1), -20), 1.8, Color(INK, 0.24))

	func _stroke_local(a: Vector2, b: Vector2, width: float, color: Color) -> void:
		draw_line(a, b, color, width, true)

	func _crown(at: Vector2, rx: float, ry: float, alpha: float, seed_value: int) -> void:
		# a crown built from many small lumps instead of one round blob
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in 13:
			var a := TAU * float(i) / 13.0 + rng.randf_range(-0.14, 0.14)
			var r := rng.randf_range(0.50, 0.82)
			var p := at + Vector2(cos(a) * rx * r, sin(a) * ry * r)
			_soft_blob(p, rx * rng.randf_range(0.28, 0.44), ry * rng.randf_range(0.26, 0.40),
				Color(MOSS, alpha * rng.randf_range(0.65, 1.0)), seed_value + i * 9, 2)
		for i in 5:
			_soft_blob(at + Vector2(rng.randf_range(-0.35, 0.35) * rx, rng.randf_range(-0.25, 0.30) * ry),
				rx * 0.52, ry * 0.46, Color(MOSS, alpha * 0.85), seed_value + 140 + i, 2)
		# underside shade and a soft top-left light
		_soft_blob(at + Vector2(0, ry * 0.40), rx * 0.84, ry * 0.34, Color(INK, alpha * 0.16), seed_value + 220, 2)
		_soft_blob(at + Vector2(-rx * 0.30, -ry * 0.34), rx * 0.40, ry * 0.28, Color(HAZE, alpha * 0.28), seed_value + 320, 2)

	func _tuft(at: Vector2, h: float, alpha: float, rng: RandomNumberGenerator) -> void:
		var blades := 3 + int(rng.randf() * 3.0)
		for b in blades:
			var spread := float(b - blades / 2) * 2.2
			var hh := h * rng.randf_range(0.55, 1.2)
			var tip := at + Vector2(spread + rng.randf_range(-4.0, 4.0), -hh)
			var mid := Vector2((at.x + tip.x) * 0.5 + rng.randf_range(-2.0, 2.0), (at.y + tip.y) * 0.5)
			draw_polyline(PackedVector2Array([at + Vector2(spread * 0.4, 0), mid, tip]),
				Color(MOSS, alpha * rng.randf_range(0.7, 1.05)), rng.randf_range(0.9, 1.4), true)

	# ---------------------------------------------------------------- layers

	func _far() -> void:
		_soft_blob(Vector2(500, 396), 268, 196, Color(0.98, 0.93, 0.84, 0.07), 100, 5)
		_soft_blob(Vector2(470, 470), 220, 120, Color(0.99, 0.95, 0.88, 0.05), 106, 4)
		_soft_blob(Vector2(438, 542), 246, 44, Color(MOSS, 0.12), 101, 3)
		_soft_blob(Vector2(650, 538), 196, 38, Color(MOSS, 0.10), 102, 3)
		_soft_blob(Vector2(520, 566), 286, 40, Color(MOSS, 0.15), 103, 3)
		_soft_blob(Vector2(386, 586), 178, 30, Color(MOSS, 0.20), 104, 3)
		_soft_blob(Vector2(656, 582), 158, 26, Color(MOSS, 0.18), 105, 3)
		var rng := RandomNumberGenerator.new()
		rng.seed = 111
		for i in 16:
			var x := rng.randf_range(298, 726)
			var y := 558.0 + sin(x * 0.02) * 4.0
			_stroke_local(Vector2(x, y), Vector2(x, y - rng.randf_range(8, 16)), 1.3, Color(INK, 0.12))
			_soft_blob(Vector2(x, y - rng.randf_range(15, 22)), rng.randf_range(5, 9), rng.randf_range(4, 8), Color(MOSS, 0.12), 120 + i, 2)

	func _mist() -> void:
		# three wavy band clusters, never a straight rule
		for band in 3:
			var y := 508.0 + float(band) * 22.0
			for i in 6:
				var x := 300.0 + float(i) * 74.0 + sin(float(band) * 2.1 + float(i)) * 12.0
				_soft_blob(Vector2(x, y + sin(float(i) * 1.3) * 7.0), 72.0, 10.0,
					Color(HAZE, 0.055 - float(band) * 0.008), 380 + band * 10 + i, 3)

	func _mid() -> void:
		# ground: several overlapping patches so no single oval edge is visible
		for i in 7:
			_soft_blob(Vector2(340.0 + float(i) * 58.0, 702.0 + sin(float(i) * 1.7) * 26.0), 122.0, 58.0,
				Color(MOSS, 0.11), 360 + i, 3)
		_soft_blob(Vector2(470, 646), 120, 44, Color(HAZE, 0.16), 303, 2)
		# winding path as overlapping soft lobes: soft, irregular shoulders
		var pts := [
			Vector2(566, 832), Vector2(556, 796), Vector2(528, 762),
			Vector2(502, 726), Vector2(486, 692), Vector2(470, 658),
			Vector2(458, 626), Vector2(462, 600),
		]
		for i in 24:
			var f := float(i) / 23.0
			var idx := mini(int(f * float(pts.size() - 1)), pts.size() - 2)
			var seg := f * float(pts.size() - 1) - float(idx)
			var p: Vector2 = (pts[idx] as Vector2).lerp(pts[idx + 1], seg)
			var w := lerpf(50.0, 6.0, f)
			_soft_blob(p, w * 0.66, w * 0.46, Color(CLEARING, 0.42), 400 + i, 2)
		for i in 24:
			var f := float(i) / 23.0
			var idx := mini(int(f * float(pts.size() - 1)), pts.size() - 2)
			var seg := f * float(pts.size() - 1) - float(idx)
			var p: Vector2 = (pts[idx] as Vector2).lerp(pts[idx + 1], seg)
			var w := lerpf(50.0, 6.0, f)
			_soft_blob(p, w * 0.30, w * 0.20, Color(0.99, 0.95, 0.85, 0.30), 430 + i, 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 305
		for i in 7:
			var f := 0.10 + float(i) * 0.12
			var idx := mini(int(f * float(pts.size() - 1)), pts.size() - 2)
			var seg := f * float(pts.size() - 1) - float(idx)
			var p: Vector2 = (pts[idx] as Vector2).lerp(pts[idx + 1], seg)
			_soft_blob(p + Vector2(rng.randf_range(-9, 9), 0), rng.randf_range(5, 9), rng.randf_range(3, 5), Color(INK, 0.10), 306 + i, 2)
		# trees
		_tree(Vector2(700, 700), Vector2(686, 474), 15.0, 4.5, -6.0)
		_tree(Vector2(330, 696), Vector2(316, 502), 13.0, 4.0, 5.0)
		_tree(Vector2(404, 688), Vector2(398, 560), 8.5, 2.8, 2.0)
		_tree(Vector2(470, 678), Vector2(466, 596), 6.0, 2.0, 1.5)
		_tree(Vector2(604, 682), Vector2(600, 606), 5.5, 2.0, -1.5)
		# bushes
		_soft_blob(Vector2(350, 648), 50, 27, Color(MOSS, 0.30), 311, 3)
		_soft_blob(Vector2(432, 656), 38, 21, Color(MOSS, 0.24), 312, 3)
		_soft_blob(Vector2(648, 652), 46, 24, Color(MOSS, 0.27), 313, 3)
		_soft_blob(Vector2(716, 666), 34, 19, Color(MOSS, 0.22), 314, 3)
		_soft_blob(Vector2(700, 702), 44, 10, Color(INK, 0.10), 321, 2)
		_soft_blob(Vector2(330, 698), 36, 9, Color(INK, 0.09), 322, 2)
		_soft_blob(Vector2(404, 690), 22, 6, Color(INK, 0.07), 323, 2)

	func _canopy() -> void:
		_crown(Vector2(686, 470), 104, 86, 0.52, 401)
		_crown(Vector2(316, 498), 86, 72, 0.48, 451)
		_crown(Vector2(398, 556), 52, 44, 0.40, 481)
		_crown(Vector2(466, 592), 37, 31, 0.34, 501)
		_crown(Vector2(600, 602), 33, 28, 0.32, 531)
		# branch hints reaching into the crowns
		_stroke_local(Vector2(690, 540), Vector2(654, 516), 2.4, Color(INK, 0.20))
		_stroke_local(Vector2(688, 520), Vector2(716, 500), 2.0, Color(INK, 0.18))
		_stroke_local(Vector2(320, 560), Vector2(292, 540), 2.2, Color(INK, 0.18))
	func _near() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 511
		_soft_blob(Vector2(500, 730), 300, 72, Color(MOSS, 0.15), 501, 3)
		_soft_blob(Vector2(566, 772), 236, 50, Color(MOSS, 0.11), 502, 2)
		# grass tufts, denser at the sides so the path stays readable
		for i in 150:
			var x := rng.randf_range(266, 754)
			var y := rng.randf_range(664, 808)
			if absf(x - 500.0) < 58.0 and y < 758.0:
				continue
			_tuft(Vector2(x, y), rng.randf_range(7, 19), rng.randf_range(0.38, 0.76), rng)
		# moss patches
		for i in 5:
			_soft_blob(Vector2(rng.randf_range(310, 706), rng.randf_range(718, 786)), rng.randf_range(44, 84), rng.randf_range(12, 22), Color(MOSS, 0.16), 520 + i, 2)
		# stones with a soft shadow
		for s in [[Vector2(410, 782), 22.0, 11.0], [Vector2(614, 756), 15.0, 8.0], [Vector2(536, 794), 12.0, 6.0]]:
			_soft_blob(s[0], s[1], s[2], Color(MOSS, 0.40), 531, 2)
			_soft_blob(s[0] + Vector2(1, s[2] * 0.7), s[1] * 1.05, s[2] * 0.45, Color(INK, 0.12), 532, 2)
		# wildflowers beside the path
		var flowers := [
			[Vector2(452, 742), GOLD], [Vector2(498, 766), Color("#F6EEDA")],
			[Vector2(560, 738), GOLD], [Vector2(606, 776), Color("#F6EEDA")],
			[Vector2(356, 762), GOLD], [Vector2(684, 750), Color("#F6EEDA")],
			[Vector2(520, 716), GOLD],
		]
		for f in flowers:
			var at: Vector2 = f[0]
			_stroke_local(at, at + Vector2(1, -10), 1.0, Color(MOSS, 0.55))
			_soft_blob(at + Vector2(1, -11), 3.4, 3.4, Color(f[1], 0.95), 541, 2)
			_soft_blob(at + Vector2(1, -11), 1.4, 1.4, Color(CLAY, 0.35), 542, 1)

	func _fore() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 601
		_soft_blob(Vector2(320, 842), 96, 36, Color(MOSS, 0.26), 611, 3)
		_soft_blob(Vector2(700, 848), 88, 32, Color(MOSS, 0.24), 612, 3)
		for i in 70:
			var x := rng.randf_range(272, 748)
			var y := rng.randf_range(810, 848)
			var h := rng.randf_range(16, 42)
			_stroke_local(Vector2(x, y), Vector2(x + rng.randf_range(-8, 6), y - h), rng.randf_range(1.2, 2.4), Color(INK, rng.randf_range(0.16, 0.38)))
			_stroke_local(Vector2(x + 2, y), Vector2(x + rng.randf_range(-8, 6) + 3, y - h * 0.8), 1.0, Color(MOSS, rng.randf_range(0.10, 0.26)))
	# ---------------------------------------------------------------- ink ring

	func _ring() -> void:
		var start := deg_to_rad(-18.0)
		var sweep := deg_to_rad(300.0)
		var steps := 520
		var rng := RandomNumberGenerator.new()
		rng.seed = 4211
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var p0 := _point(start + sweep * t0, rng)
			var p1 := _point(start + sweep * t1, rng)
			draw_line(p0, p1, Color(CLAY, 0.05), 13.0, true)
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
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var p0 := _point(start + sweep * t0, rng) * 0.985 + CENTER * 0.015
			var p1 := _point(start + sweep * t1, rng) * 0.985 + CENTER * 0.015
			if rng.randf() < 0.25:
				continue
			draw_line(p0, p1, Color(INK, 0.16), 1.4, true)
		for end_t in [0.0, 1.0]:
			var base := _point(start + sweep * end_t, rng)
			for j in 7:
				var off := Vector2(rng.randf_range(-26, 26), rng.randf_range(-26, 26))
				draw_circle(base + off, rng.randf_range(0.8, 2.6), Color(INK, rng.randf_range(0.12, 0.42)))

	func _point(angle: float, rng: RandomNumberGenerator) -> Vector2:
		var wobble := 1.0 + 0.016 * sin(angle * 3.0 + 1.1) + 0.010 * sin(angle * 7.0 + 0.5)
		var r := RADIUS * wobble + rng.randf_range(-2.2, 2.2)
		return CENTER + Vector2(cos(angle), sin(angle)) * r
