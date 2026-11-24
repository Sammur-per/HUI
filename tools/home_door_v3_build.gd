extends SceneTree

# HUI M7 V3 · stroke-based painterly study of the ring forest.
#
# HONEST SCOPE: this environment has no image-generation model, so this is NOT an
# AI illustration. It is a procedural painting *study*: foliage is built from
# thousands of tapered brush strokes along branch skeletons, instead of the
# circle/ellipse clusters V2 used. It is a technique upgrade meant to show the
# direction and to size the real illustration job, not a substitute for it.
#
# Reused unchanged from V2 (byte copies, V2 originals untouched): far, mist, fore,
# ring. Repainted: mid (no bushes), canopy (crowns + bushes in strokes), near.

const OUT_WB := "res://asset_studio/生成/HUI-SHARED-ENV-0001-v3/"
const OUT_PROTO := "res://assets/prototype/home_door/v3/"
const V2_PROTO := "res://assets/prototype/home_door/v2/"

const PAPER := Color("#F1E6CE")
const MOSS := Color("#A4AD91")
const INK := Color("#314C4A")
const CLAY := Color("#B77D55")
const GOLD := Color("#D5A44C")
const HAZE := Color("#FBF3E2")
const CLEARING := Color("#EFDFBC")

# foliage palette: muted, four tones, no pure circles anywhere
const F_DEEP := Color("#6B7A60")
const F_MID := Color("#869479")
const F_LIGHT := Color("#9FAA8F")
const F_PALE := Color("#C2C8AA")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_WB)
	DirAccess.make_dir_recursive_absolute(OUT_PROTO)
	for layer in ["far", "mist", "fore", "ring"]:
		var src := ProjectSettings.globalize_path(V2_PROTO + "door_v2_%s_1024.png" % layer)
		var a := ProjectSettings.globalize_path(OUT_PROTO + "door_v3_%s_1024.png" % layer)
		var b := ProjectSettings.globalize_path(OUT_WB + "door_v3_%s_1024.png" % layer)
		DirAccess.copy_absolute(src, a)
		DirAccess.copy_absolute(src, b)
		print("DOOR_V3 reuse ", layer)
	for layer in ["mid", "canopy", "near"]:
		await _build_layer(layer)
	await _build_previews()
	print("DOOR_V3_BUILD_DONE")
	quit(0)

func _render_image(layer: String, bg: Color) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var drawer := V3Drawer.new()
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

func _circular_mask(img: Image, vignette: bool) -> void:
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

func _hash01(x: int, y: int, seed_value: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_value * 1442695040888963407) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0

func _grain(img: Image, strength: float, seed_value: int) -> void:
	for y in 1024:
		for x in 1024:
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var n := 0.80 + 0.40 * _hash01(x, y, seed_value)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(c.a * (1.0 - strength + strength * n), 0.0, 1.0)))

func _save(img: Image, layer: String, vignette := false) -> void:
	var rgba := img
	_circular_mask(rgba, vignette)
	_grain(rgba, 0.24, 1300 + layer.length())
	var name := "door_v3_%s_1024.png" % layer
	print("DOOR_V3 ", name, " wb=", rgba.save_png(OUT_WB + name), " proto=", rgba.save_png(OUT_PROTO + name))

func _build_layer(layer: String) -> void:
	var over_paper: Image = await _render_image(layer, PAPER)
	var over_black: Image = await _render_image(layer, Color(0, 0, 0))
	_save(_recover_alpha(over_paper, over_black), layer, layer == "near")

# ---------------------------------------------------------------- previews

func _load(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))

func _compose(layers: Array) -> Image:
	var out := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	out.fill(PAPER)
	for path in layers:
		var img: Image = _load(path)
		out.blend_rect(img, Rect2i(0, 0, 1024, 1024), Vector2i.ZERO)
	return out

func _build_previews() -> void:
	var order := ["far", "mist", "mid", "canopy", "near", "fore", "ring"]
	var paths: Array = []
	for layer in order:
		paths.append(OUT_PROTO + "door_v3_%s_1024.png" % layer)
	var composite := _compose(paths)
	composite.save_png(OUT_WB + "door_v3_composite_preview.png")
	composite.save_png(OUT_PROTO + "door_v3_composite_preview.png")
	print("DOOR_V3 composite")
	# per-layer previews over paper, 512 each
	for layer in order:
		var single := _compose([OUT_PROTO + "door_v3_%s_1024.png" % layer])
		single.resize(512, 512, Image.INTERPOLATE_CUBIC)
		single.save_png(OUT_WB + "layer_%s_512.png" % layer)
	await _contact_sheet(order)

func _contact_sheet(order: Array) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(2100, 1160)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	root.add_child(vp)
	var sheet := ContactSheet.new()
	for layer in order:
		sheet.images.append(ImageTexture.create_from_image(_load(OUT_WB + "layer_%s_512.png" % layer)))
	vp.add_child(sheet)
	for i in 5:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	print("DOOR_V3 contact sheet err=", img.save_png(OUT_WB + "door_v3_layer_sheet.png"))
	vp.queue_free()
	await process_frame

class ContactSheet extends Node2D:
	var images: Array = []
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 2100, 1160), Color("#F1E6CE"))
		draw_string(ThemeDB.fallback_font, Vector2(24, 36), "V3 layers over paper, 1024 canvases shown at 512", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#314C4A"))
		var names := ["far", "mist", "mid", "canopy", "near", "fore", "ring"]
		for i in images.size():
			var col := i % 4
			var row := int(i / 4)
			var at := Vector2(24 + col * 516, 60 + row * 540)
			draw_texture_rect(images[i], Rect2(at, Vector2(500, 500)), false)
			draw_string(ThemeDB.fallback_font, at + Vector2(4, 522), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#314C4A"))

# ---------------------------------------------------------------- drawer

class V3Drawer extends Node2D:
	var layer := "canopy"
	var bg := Color("#F1E6CE")

	const CENTER := Vector2(512, 512)
	const INK := Color("#314C4A")
	const MOSS := Color("#A4AD91")
	const CLAY := Color("#B77D55")
	const GOLD := Color("#D5A44C")
	const HAZE := Color("#FBF3E2")
	const CLEARING := Color("#EFDFBC")
	const F_DEEP := Color("#6B7A60")
	const F_MID := Color("#869479")
	const F_LIGHT := Color("#9FAA8F")
	const F_PALE := Color("#C2C8AA")

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1024, 1024), bg)
		match layer:
			"mid":
				_mid()
			"canopy":
				_canopy()
			"near":
				_near()

	# ---- helpers

	func _blob(at: Vector2, rx: float, ry: float, color: Color, seed_value: int, steps := 44) -> void:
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
			_blob(at + Vector2(float(i - 1) * 1.6, float(i - 1) * -1.2), rx * k, ry * k,
				Color(color, color.a / float(layers)), seed_value + i * 13)

	func _tapered(from: Vector2, to: Vector2, w_from: float, w_to: float, color: Color) -> void:
		var dir := (to - from).normalized()
		var n := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([
			from + n * w_from * 0.5, to + n * w_to * 0.5, to - n * w_to * 0.5, from - n * w_from * 0.5
		]), color)

	func _line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
		draw_line(a, b, color, width, true)

	# ---- a brush dab: thick at the root, thinning to the tip, plus a tail flick
	func _dab(pos: Vector2, ang: float, length: float, width: float, color: Color) -> void:
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(pos, pos + dir * length * 0.60, color, width, true)
		draw_line(pos + dir * length * 0.55, pos + dir * length, Color(color, color.a * 0.8), width * 0.55, true)

	# ---- crown: wash + branch skeleton + three stroke passes + escaping flecks
	func _crown(at: Vector2, rx: float, ry: float, seed_value: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		# 1. base wash: mass only, deliberately soft so the silhouette is set by strokes
		_soft_blob(at + Vector2(0, ry * 0.02), rx * 0.94, ry * 0.88, Color(F_MID, 0.34), seed_value + 5, 4)
		_soft_blob(at + Vector2(0, ry * 0.30), rx * 0.80, ry * 0.55, Color(F_DEEP, 0.16), seed_value + 9, 3)
		# 2. branch skeleton climbing into the crown
		for b in 3:
			var a := -PI * 0.5 + (float(b) - 1.0) * 0.70 + rng.randf_range(-0.12, 0.12)
			var from := at + Vector2(0, ry * 0.80)
			var bend := from.lerp(at + Vector2(cos(a) * rx * 0.55, sin(a) * ry * 0.40), 0.5) + Vector2(rng.randf_range(-6, 6), 0)
			var to := at + Vector2(cos(a) * rx * 0.70, sin(a) * ry * 0.62)
			draw_polyline(PackedVector2Array([from, bend, to]), Color(INK, 0.19), 2.2, true)
			for tw in 2:
				var f := 0.45 + float(tw) * 0.25
				var twig := bend.lerp(to, f)
				_line(twig, twig + Vector2(cos(a + 0.7) * rx * 0.22, sin(a + 0.7) * ry * 0.22), 1.1, Color(INK, 0.13))
		# 3. leaf strokes, back to front
		# volume pass: broad soft dabs that give the crown weight
		var mass := int(clampf(rx * ry / 26.0, 40, 160))
		for i in mass:
			var t := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.92
			var p := at + Vector2(cos(t) * rx * r, sin(t) * ry * r)
			_dab(p, rng.randf_range(-0.6, 0.6) - 0.2, rng.randf_range(9.0, 17.0), rng.randf_range(2.4, 4.2),
				Color(F_MID, rng.randf_range(0.16, 0.30)))
		var count := int(clampf(rx * ry / 3.6, 420, 1900))
		var tones := [F_DEEP, F_MID, F_LIGHT]
		for pi in 3:
			var tone: Color = tones[pi]
			var alpha_base := 0.36 + float(pi) * 0.12
			var strokes := count / 3
			for i in strokes:
				var t := rng.randf() * TAU
				var rim := (i % 10) < 5
				var r := (0.86 + rng.randf() * 0.30) if rim else sqrt(rng.randf()) * 0.92
				var wob := 1.0 + 0.10 * sin(t * 3.0 + float(seed_value)) + 0.07 * sin(t * 7.0 + 1.7)
				var p := at + Vector2(cos(t) * rx * r * wob, sin(t) * ry * r * wob)
				var rel := (p - at) / Vector2(maxf(1.0, rx), maxf(1.0, ry))
				var lit := clampf(0.55 - rel.x * 0.55 - rel.y * 0.55, 0.0, 1.0)
				var col := tone.lerp(F_PALE, lit * 0.55)
				var ang := rng.randf_range(-0.55, 0.55) + (0.45 if pi == 2 else -0.15)
				_dab(p, ang, rng.randf_range(5.0, 13.0), rng.randf_range(1.2, 2.8),
					Color(col, alpha_base * rng.randf_range(0.55, 1.15)))
		# 4. flecks escaping the silhouette (organic edge)
		for i in 26:
			var t := rng.randf() * TAU
			var p := at + Vector2(cos(t) * rx * 1.04, sin(t) * ry * 1.04)
			_dab(p, rng.randf() * TAU, rng.randf_range(2.5, 6.5), 1.0, Color(F_MID, 0.20))

	func _bush(at: Vector2, rx: float, ry: float, seed_value: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		_soft_blob(at, rx * 0.85, ry * 0.8, Color(F_MID, 0.16), seed_value + 5, 2)
		var count := int(clampf(rx * ry / 3.0, 110, 380))
		for i in count:
			var t := rng.randf() * TAU
			var r := sqrt(rng.randf()) * (1.0 + 0.12 * sin(t * 4.0 + float(seed_value)))
			var p := at + Vector2(cos(t) * rx * r, sin(t) * ry * r)
			var tone: Color = F_DEEP if (i % 3 == 0) else (F_MID if (i % 3 == 1) else F_LIGHT)
			_dab(p, rng.randf_range(-0.7, 0.7) - 0.9, rng.randf_range(3.0, 7.0), rng.randf_range(0.9, 1.8),
				Color(tone, rng.randf_range(0.24, 0.58)))

	func _tree(base: Vector2, top: Vector2, base_w: float, top_w: float, bend: float) -> void:
		var mid := base.lerp(top, 0.55) + Vector2(bend, 0)
		_tapered(base, mid, base_w, (base_w + top_w) * 0.55, Color(INK, 0.46))
		_tapered(mid, top, (base_w + top_w) * 0.55, top_w, Color(INK, 0.40))
		_tapered(base + Vector2(-base_w * 0.08, 0), base + Vector2(-base_w * 0.85, 3), base_w * 0.5, 1.0, Color(INK, 0.26))
		_tapered(base + Vector2(base_w * 0.08, 0), base + Vector2(base_w * 0.75, 3), base_w * 0.5, 1.0, Color(INK, 0.24))
		for i in 4:
			var f := 0.12 + float(i) * 0.18
			var p: Vector2 = base.lerp(mid, f)
			_line(p + Vector2(-base_w * 0.28, 0), p + Vector2(base_w * 0.26, -3), 1.0, Color(INK, 0.16))

	# ---- layers

	func _mid() -> void:
		# ground patches, clearing light, winding path, trunks (no bushes: they are painted in canopy)
		for i in 7:
			_soft_blob(Vector2(340.0 + float(i) * 58.0, 702.0 + sin(float(i) * 1.7) * 26.0), 122.0, 58.0, Color(MOSS, 0.11), 360 + i, 3)
		_soft_blob(Vector2(470, 646), 120, 44, Color(HAZE, 0.16), 303, 2)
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
			_soft_blob(p, w * 0.30, w * 0.20, Color(0.99, 0.95, 0.85, 0.30), 430 + i, 2)
		_tree(Vector2(700, 700), Vector2(686, 474), 15.0, 4.5, -6.0)
		_tree(Vector2(330, 696), Vector2(316, 502), 13.0, 4.0, 5.0)
		_tree(Vector2(404, 688), Vector2(398, 560), 8.5, 2.8, 2.0)
		_tree(Vector2(470, 678), Vector2(466, 596), 6.0, 2.0, 1.5)
		_tree(Vector2(604, 682), Vector2(600, 606), 5.5, 2.0, -1.5)
		_soft_blob(Vector2(700, 702), 44, 10, Color(INK, 0.10), 321, 2)
		_soft_blob(Vector2(330, 698), 36, 9, Color(INK, 0.09), 322, 2)
		_soft_blob(Vector2(404, 690), 22, 6, Color(INK, 0.07), 323, 2)

	func _canopy() -> void:
		_crown(Vector2(686, 470), 106, 88, 401)
		_crown(Vector2(316, 498), 88, 74, 451)
		_crown(Vector2(398, 556), 54, 46, 481)
		_crown(Vector2(466, 592), 38, 32, 501)
		_crown(Vector2(600, 602), 34, 29, 531)
		# bushes painted with the same stroke language
		_bush(Vector2(350, 648), 52, 28, 611)
		_bush(Vector2(432, 656), 40, 22, 631)
		_bush(Vector2(648, 652), 48, 25, 651)
		_bush(Vector2(716, 666), 36, 20, 671)

	func _near() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 511
		_soft_blob(Vector2(500, 730), 300, 72, Color(MOSS, 0.15), 501, 3)
		_soft_blob(Vector2(566, 772), 236, 50, Color(MOSS, 0.11), 502, 2)
		# grass in two depth passes: short dark behind, long pale in front
		for pi in 2:
			var tone: Color = F_DEEP if pi == 0 else F_LIGHT
			var count := 90 if pi == 0 else 70
			for i in count:
				var x := rng.randf_range(262, 758)
				var y := rng.randf_range(660, 800)
				if absf(x - 500.0) < 58.0 and y < 758.0:
					continue
				var h := rng.randf_range(6, 13) if pi == 0 else rng.randf_range(12, 22)
				var blades := 3 + int(rng.randf() * 3.0)
				for b in blades:
					var spread := float(b - blades / 2) * 2.2
					var tip := Vector2(x + spread + rng.randf_range(-4, 4), y - h * rng.randf_range(0.6, 1.2))
					var ctrl := Vector2((x + tip.x) * 0.5 + rng.randf_range(-2, 2), (y + tip.y) * 0.5)
					draw_polyline(PackedVector2Array([Vector2(x + spread * 0.4, y), ctrl, tip]),
						Color(tone, rng.randf_range(0.22, 0.55)), rng.randf_range(0.9, 1.4), true)
		# moss, stones, flowers
		for i in 5:
			_soft_blob(Vector2(rng.randf_range(310, 706), rng.randf_range(718, 786)), rng.randf_range(44, 84), rng.randf_range(12, 22), Color(MOSS, 0.16), 520 + i, 2)
		for s in [[Vector2(410, 782), 22.0, 11.0], [Vector2(614, 756), 15.0, 8.0], [Vector2(536, 794), 12.0, 6.0]]:
			_soft_blob(s[0], s[1], s[2], Color(MOSS, 0.40), 531, 2)
			_soft_blob(s[0] + Vector2(1, s[2] * 0.7), s[1] * 1.05, s[2] * 0.45, Color(INK, 0.12), 532, 2)
		var flowers := [
			[Vector2(452, 742), GOLD], [Vector2(498, 766), Color("#F6EEDA")],
			[Vector2(560, 738), GOLD], [Vector2(606, 776), Color("#F6EEDA")],
			[Vector2(356, 762), GOLD], [Vector2(684, 750), Color("#F6EEDA")],
			[Vector2(520, 716), GOLD],
		]
		for f in flowers:
			var at: Vector2 = f[0]
			_line(at, at + Vector2(1, -10), 1.0, Color(MOSS, 0.55))
			for petal in 3:
				var a := TAU * float(petal) / 3.0
				_soft_blob(at + Vector2(1, -11) + Vector2(cos(a) * 2.4, sin(a) * 2.4), 2.0, 2.0, Color(f[1], 0.85), 541, 1)
			_soft_blob(at + Vector2(1, -11), 1.2, 1.2, Color(CLAY, 0.40), 542, 1)
