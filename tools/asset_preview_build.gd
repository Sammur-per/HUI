extends SceneTree

# HUI Asset Studio phase 2 · preview builder
# Renders design comps into asset_studio/生成/ (that tree is .gdignore'd, so the
# previews never enter Godot's import pipeline or the APK).
#
# These are design previews, not final art: the vole sheet is a proportion /
# pose / palette comp, the textures are the proposed seamless overlays.

const OUT_BIO := "res://asset_studio/生成/HUI-FOX-BIO-0001/"
const OUT_PAPER := "res://asset_studio/生成/HUI-SHARED-TEX-0001/"
const OUT_RIPPLE := "res://asset_studio/生成/HUI-SHARED-TEX-0002/"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_BIO)
	DirAccess.make_dir_recursive_absolute(OUT_PAPER)
	DirAccess.make_dir_recursive_absolute(OUT_RIPPLE)
	await _build_vole_sheet()
	await _build_vole_compare()
	await _build_textures()
	await _build_tiling_check()
	await _build_in_game_compare()
	print("PREVIEW_DONE")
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
	if img == null or img.is_empty():
		push_error("empty render " + path)
		vp.queue_free()
		return
	var err := img.save_png(path)
	print("PREVIEW ", path, " ", w, "x", h, " err=", err)
	vp.queue_free()
	await process_frame

# --------------------------------------------------------------------- drawer

class PreviewDrawer extends Node2D:
	var mode := "sheet"
	var squirrel_tex: Texture2D
	var hare_tex: Texture2D
	var shot_tex: Texture2D
	var paper_tex: Texture2D
	var ripple_tex: Texture2D

	const PAPER := Color("#F1E6CE")
	const INK := Color("#314C4A")
	const MOSS := Color("#A4AD91")
	const CLAY := Color("#B77D55")

	# vole palette: cooler and greyer than the rusty squirrel, greyer than the
	# tawny hare, so the three small animals stay distinguishable at 44-90 px.
	const FUR_DARK := Color("#6E6355")
	const FUR_BASE := Color("#8C7F6C")
	const FUR_MID := Color("#9B8D78")
	const FUR_LIGHT := Color("#AFA086")
	const BELLY := Color("#E6DAC2")
	const NOSE := Color("#C2A196")

	const CELL_W := 634.5
	const CELL_H := 620.0

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		# nearest filtering keeps the tiling check honest: linear sampling would
		# blend the tile edge with transparency and fake a lighter seam.
		if mode == "tiling":
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		match mode:
			"sheet":
				_sheet()
			"compare":
				_compare()
			"tiling":
				_tiling()
			"design":
				_design_sheet()
			"ingame":
				_ingame()

	func _label(text: String, at: Vector2, size: int, color: Color) -> void:
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	func _ellipse(center: Vector2, rx: float, ry: float, color: Color, steps := 30) -> void:
		var pts := PackedVector2Array()
		for i in steps:
			var a := TAU * float(i) / float(steps)
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, color)

	# ---- one vole, drawn in a local space where body height == 100 ----

	func _vole(pose: String, at: Vector2, unit: float, ground := true) -> void:
		var sc := unit / 100.0
		draw_set_transform(at, 0, Vector2.ONE * sc)
		match pose:
			"peek":
				_vole_peek()
			"back":
				_vole_back(ground)
			"left":
				_vole_side(-1.0, ground)
			_:
				_vole_side(1.0, ground)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	func _fur(center: Vector2, rx: float, ry: float, angle: float, count: int, color: Color, seed_value: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in count:
			var t := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.9
			var p := center + Vector2(cos(t) * rx * r, sin(t) * ry * r)
			var length := 4.0 + rng.randf() * 7.0
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(p, p + dir * length, color, 0.9, true)

	func _side_shadow() -> void:
		_ellipse(Vector2(0, 4), 46, 11, Color(INK, 0.10))

	func _vole_side(s: float, ground: bool) -> void:
		if ground:
			_side_shadow()
		# paws (short legs are a vole cue)
		_ellipse(Vector2(-58 * s, -9), 15, 8, FUR_DARK)
		_ellipse(Vector2(-36 * s, -7), 14, 7, FUR_DARK)
		_ellipse(Vector2(30 * s, -9), 17, 8, FUR_DARK)
		_ellipse(Vector2(52 * s, -7), 14, 7, FUR_DARK)
		# tail: very short, thin, lowest point of the silhouette
		draw_line(Vector2(74 * s, -32), Vector2(90 * s, -26), FUR_DARK, 6.0, true)
		draw_line(Vector2(90 * s, -26), Vector2(96 * s, -28), FUR_DARK, 3.0, true)
		# body masses: stocky, no visible neck
		_ellipse(Vector2(34 * s, -54), 45, 43, FUR_MID)
		_ellipse(Vector2(-4 * s, -53), 66, 44, FUR_BASE)
		_ellipse(Vector2(-44 * s, -49), 37, 36, FUR_BASE)
		_ellipse(Vector2(-22 * s, -28), 45, 18, BELLY)
		# fur direction
		_fur(Vector2(8 * s, -56), 60, 38, 0.15 * s, 85, Color(FUR_DARK, 0.30), 11)
		_fur(Vector2(-16 * s, -44), 48, 25, -0.25 * s, 40, Color(FUR_LIGHT, 0.26), 12)
		# head: wide, blunt, short muzzle
		_ellipse(Vector2(-88 * s, -60), 34, 28, FUR_LIGHT)
		_ellipse(Vector2(-115 * s, -54), 18, 13, FUR_LIGHT)
		_fur(Vector2(-88 * s, -61), 33, 27, 1.35, 24, Color(FUR_MID, 0.40), 13)
		# tiny low ear
		_ellipse(Vector2(-76 * s, -83), 8.5, 7.5, FUR_MID)
		_ellipse(Vector2(-76 * s, -84), 4.2, 3.4, Color(NOSE, 0.40))
		# eye
		draw_circle(Vector2(-100 * s, -65), 4.6, INK)
		draw_circle(Vector2(-101.2 * s, -66.4), 1.5, Color(1, 1, 1, 0.85))
		# nose + whiskers
		draw_circle(Vector2(-130 * s, -54), 4.4, NOSE)
		for i in 4:
			var y := -61.0 + float(i) * 3.5
			draw_line(Vector2(-127 * s, y), Vector2(-150 * s, y - 3.0 + float(i) * 2.0), Color(INK, 0.30), 1.0, true)
		# contour accents
		draw_arc(Vector2(34 * s, -54), 45, PI * 0.45, PI * 1.55, 28, Color(INK, 0.30), 1.4, true)
		draw_arc(Vector2(-88 * s, -60), 31, PI * 0.7, PI * 1.6, 24, Color(INK, 0.30), 1.4, true)

	func _vole_back(ground: bool) -> void:
		if ground:
			_side_shadow()
		_ellipse(Vector2(-28, -7), 14, 7, FUR_DARK)
		_ellipse(Vector2(28, -7), 14, 7, FUR_DARK)
		_ellipse(Vector2(0, -50), 60, 47, FUR_MID)
		_ellipse(Vector2(0, -92), 39, 29, FUR_BASE)
		_ellipse(Vector2(-25, -105), 10, 9, FUR_MID)
		_ellipse(Vector2(25, -105), 10, 9, FUR_MID)
		_ellipse(Vector2(0, -64), 33, 21, Color(FUR_DARK, 0.22))
		draw_line(Vector2(0, -18), Vector2(0, -3), FUR_DARK, 6.0, true)
		_fur(Vector2(0, -54), 52, 41, -PI * 0.5, 75, Color(FUR_DARK, 0.30), 21)
		_fur(Vector2(0, -90), 33, 25, -PI * 0.5, 28, Color(FUR_LIGHT, 0.26), 22)
		draw_arc(Vector2(0, -50), 60, PI * 0.08, PI * 0.92, 28, Color(INK, 0.28), 1.4, true)

	func _vole_peek() -> void:
		# head and shoulders, then the hole rim drawn on top so the body reads as
		# cut off — the same situation as the in-game placeholder.
		_ellipse(Vector2(0, -44), 52, 40, FUR_BASE)
		_ellipse(Vector2(0, -62), 43, 33, FUR_LIGHT)
		_ellipse(Vector2(-26, -91), 9, 8, FUR_MID)
		_ellipse(Vector2(26, -91), 9, 8, FUR_MID)
		_ellipse(Vector2(-26, -92), 4.2, 3.4, Color(NOSE, 0.40))
		_ellipse(Vector2(26, -92), 4.2, 3.4, Color(NOSE, 0.40))
		_ellipse(Vector2(0, -36), 25, 13, BELLY)
		_fur(Vector2(0, -50), 45, 33, -PI * 0.5, 50, Color(FUR_DARK, 0.28), 31)
		_fur(Vector2(0, -64), 36, 27, PI * 0.5, 22, Color(FUR_LIGHT, 0.24), 32)
		draw_circle(Vector2(-17, -68), 4.8, INK)
		draw_circle(Vector2(17, -68), 4.8, INK)
		draw_circle(Vector2(-18.2, -69.4), 1.5, Color(1, 1, 1, 0.85))
		draw_circle(Vector2(15.8, -69.4), 1.5, Color(1, 1, 1, 0.85))
		draw_circle(Vector2(0, -48), 4.8, NOSE)
		for i in 3:
			draw_line(Vector2(-7, -46 + i * 3), Vector2(-38, -50 + i * 5), Color(INK, 0.30), 1.0, true)
			draw_line(Vector2(7, -46 + i * 3), Vector2(38, -50 + i * 5), Color(INK, 0.30), 1.0, true)
		draw_arc(Vector2(0, -62), 43, PI * 1.05, PI * 1.95, 26, Color(INK, 0.30), 1.4, true)
		# hole: colours taken from scripts/core/vole_hole.gd so the comp matches
		_ellipse(Vector2(0, 0), 30, 17, Color("#B9AA86"))
		_ellipse(Vector2(0, -1), 19, 10, Color("#655D4F"))
		draw_arc(Vector2.ZERO, 29, 0, TAU, 40, Color("#7F8168"), 1.6, true)
		for index in 5:
			var p := Vector2(-30 + index * 15, 8 + sin(index * 2.1) * 4)
			draw_line(p, p + Vector2(3, -4), MOSS, 1.2, true)

	# ---- layouts ----

	func _sheet() -> void:
		_grid(Vector2.ZERO, true)

	func _grid(at: Vector2, with_labels: bool) -> void:
		draw_rect(Rect2(at, Vector2(1269, 1240)), PAPER)
		draw_line(at + Vector2(CELL_W, 0), at + Vector2(CELL_W, 1240), Color(MOSS, 0.30), 2.0, true)
		draw_line(at + Vector2(0, CELL_H), at + Vector2(1269, CELL_H), Color(MOSS, 0.30), 2.0, true)
		var cells := [
			[0, 0, "peek", "A  PEEK  (hole)"],
			[1, 0, "back", "B  BACK"],
			[0, 1, "left", "C  LEFT"],
			[1, 1, "right", "D  RIGHT"],
		]
		for cell in cells:
			var ground: Vector2 = at + Vector2(float(cell[0]) * CELL_W + CELL_W * 0.5, float(cell[1]) * CELL_H + CELL_H * 0.80)
			_vole(cell[2], ground, 190.0)
			if with_labels:
				_label(cell[3], at + Vector2(float(cell[0]) * CELL_W + 26, float(cell[1]) * CELL_H + 46), 24, Color(INK, 0.42))
		if with_labels:
			var side: Vector2 = at + Vector2(CELL_W * 1.5, CELL_H * 1.80)
			draw_line(side + Vector2(-132, 46), side + Vector2(-132, -130), Color(CLAY, 0.55), 2.0, true)
			draw_line(side + Vector2(100, 46), side + Vector2(100, -130), Color(CLAY, 0.55), 2.0, true)
			_label("1.0H", side + Vector2(-126, -140), 20, Color(CLAY, 0.85))
			_label("1.5H", side + Vector2(-126, 76), 20, Color(CLAY, 0.85))
			_label("tail 0.07H", side + Vector2(-60, 110), 18, Color(CLAY, 0.85))

	func _design_sheet() -> void:
		draw_rect(Rect2(0, 0, 1400, 1470), Color("#F7EFDD"))
		_label("HUI-FOX-BIO-0001    VOLE    four-direction design comp", Vector2(50, 62), 34, INK)
		_label("sheet 1269x1240   cells 2x2 of 634.5x620   proposed display height 44   ground anchor = cell bottom centre", Vector2(50, 104), 20, Color(INK, 0.6))
		_grid(Vector2(65, 140), true)
		_label("palette   fur #8C7F6C   fur-dark #6E6355   belly #E6DAC2   nose #C2A196   contour #314C4A at 30%", Vector2(50, 1420), 20, Color(INK, 0.62))
		_label("cues: blunt muzzle / tiny low ear / very short tail / no neck / low stance - deliberately unlike fox, squirrel and hare", Vector2(50, 1452), 20, Color(CLAY, 0.9))

	func _compare() -> void:
		draw_rect(Rect2(0, 0, 1500, 980), PAPER)
		_label("STYLE CHECK   vole vs the existing cast", Vector2(40, 52), 28, INK)
		_label("left/middle: crops from the real sheets   right: this design comp", Vector2(40, 86), 18, Color(INK, 0.55))
		var sq := AtlasTexture.new()
		sq.atlas = squirrel_tex
		sq.region = Rect2(0, CELL_H, CELL_W, CELL_H)
		draw_texture_rect(sq, Rect2(60, 120, 300, 293), false)
		_label("SQUIRREL   display 72", Vector2(60, 450), 20, Color(INK, 0.7))
		var hr := AtlasTexture.new()
		hr.atlas = hare_tex
		hr.region = Rect2(CELL_W, CELL_H, CELL_W, CELL_H)
		draw_texture_rect(hr, Rect2(430, 120, 300, 293), false)
		_label("HARE   display 90", Vector2(430, 450), 20, Color(INK, 0.7))
		_vole("right", Vector2(1130, 500), 250.0)
		_label("VOLE   display 44 (proposed)", Vector2(960, 545), 20, Color(CLAY, 0.95))
		draw_line(Vector2(40, 600), Vector2(1460, 600), Color(MOSS, 0.45), 2.0, true)
		_label("CURRENT placeholder (vole_hole.gd)  3x", Vector2(40, 650), 20, Color(INK, 0.65))
		draw_set_transform(Vector2(140, 880), 0, Vector2.ONE * 3.0)
		draw_circle(Vector2(-10, -16), 5, Color("#9E8C70"))
		draw_circle(Vector2(10, -16), 5, Color("#9E8C70"))
		draw_circle(Vector2(0, -14), 12, Color("#B6A181"))
		draw_arc(Vector2(0, -14), 12, PI, TAU, 24, Color("#697362"), 1, true)
		draw_circle(Vector2(-5, -16), 1.8, Color("#314C4A"))
		draw_circle(Vector2(5, -16), 1.8, Color("#314C4A"))
		draw_circle(Vector2(0, -9), 2, Color("#655D4F"))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_label("PROPOSED peek head  2.2x", Vector2(760, 650), 20, Color(INK, 0.65))
		_vole("peek", Vector2(900, 900), 220.0, false)

	func _tiling() -> void:
		draw_rect(Rect2(0, 0, 2200, 1240), PAPER)
		_label("TILING CHECK   each panel = 2x2 tiles of 512 (1024 area). A seam would be a visible line at the panel centre.", Vector2(30, 48), 24, INK)
		draw_texture_rect(paper_tex, Rect2(40, 80, 1024, 1024), true)
		draw_texture_rect(ripple_tex, Rect2(1130, 80, 1024, 1024), true)
		_label("PAPER  HUI-SHARED-TEX-0001  seam_v=0.0047 seam_h=0.0037 (interior 0.0040)", Vector2(40, 1148), 20, Color(INK, 0.7))
		_label("RIPPLE  HUI-SHARED-TEX-0002  seam_v=0.0009 seam_h=0.0011 (interior 0.0011)", Vector2(1130, 1148), 20, Color(INK, 0.7))

	func _ingame() -> void:
		draw_rect(Rect2(0, 0, 2630, 1010), Color("#3A3F3B"))
		_label("IN-GAME CHECK   real 1280x720 screenshot   left: current   right: proposed paper overlay", Vector2(30, 44), 26, Color("#EFE9DA"))
		draw_texture_rect(shot_tex, Rect2(30, 70, 1280, 720), false)
		draw_texture_rect(shot_tex, Rect2(1330, 70, 1280, 720), false)
		draw_texture_rect(paper_tex, Rect2(1330, 70, 1280, 720), true)
		_label("CURRENT  program-drawn fibres", Vector2(30, 812), 20, Color("#EFE9DA"))
		_label("PROPOSED  paper texture overlay only - no layout change", Vector2(1330, 812), 20, Color("#EFE9DA"))
		# ripple is for water areas that do not exist on this screen, so it is
		# shown as swatches outside the UI instead of being pasted over buttons.
		_label("RIPPLE swatch  over paper", Vector2(30, 872), 20, Color("#EFE9DA"))
		_label("RIPPLE swatch  over moss", Vector2(700, 872), 20, Color("#EFE9DA"))
		draw_rect(Rect2(30, 890, 620, 100), PAPER)
		draw_texture_rect(ripple_tex, Rect2(30, 890, 620, 100), true)
		draw_rect(Rect2(700, 890, 620, 100), MOSS)
		draw_texture_rect(ripple_tex, Rect2(700, 890, 620, 100), true)

# -------------------------------------------------------------- texture maths

func _lattice(seed_value: int, freq: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := []
	for i in freq * freq:
		out.append(rng.randf())
	return out

func _periodic_noise(x: int, y: int, size: int, lattice: Array, freq: int) -> float:
	var fx := float(x) / float(size) * float(freq)
	var fy := float(y) / float(size) * float(freq)
	var x0 := int(floor(fx)) % freq
	var y0 := int(floor(fy)) % freq
	var x1 := (x0 + 1) % freq
	var y1 := (y0 + 1) % freq
	var tx: float = fx - floor(fx)
	var ty: float = fy - floor(fy)
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a: float = lattice[y0 * freq + x0]
	var b: float = lattice[y0 * freq + x1]
	var c: float = lattice[y1 * freq + x0]
	var d: float = lattice[y1 * freq + x1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)

func _make_paper(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var l1 := _lattice(7001, 8)
	var l2 := _lattice(7002, 24)
	for y in size:
		for x in size:
			var n := _periodic_noise(x, y, size, l1, 8) * 0.65 + _periodic_noise(x, y, size, l2, 24) * 0.35
			var a := maxf(0.0, n - 0.42) * 0.07
			img.set_pixel(x, y, Color(0.78, 0.71, 0.58, a))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7003
	var fibres := int(float(size * size) / 260.0)
	for i in fibres:
		var x := rng.randf() * float(size)
		var y := rng.randf() * float(size)
		var length := 3.0 + rng.randf() * 9.0
		var ang := rng.randf() * TAU
		var steps := int(length) + 1
		var light := rng.randf() < 0.25
		var col := Color(0.99, 0.96, 0.90, 0.10 + rng.randf() * 0.10) if light else Color(0.66, 0.58, 0.44, 0.05 + rng.randf() * 0.07)
		for s in steps:
			var t := float(s) / float(steps)
			var px := posmod(int(round(x + cos(ang) * length * t)), size)
			var py := posmod(int(round(y + sin(ang) * length * t)), size)
			img.set_pixel(px, py, col)
	for i in int(float(size * size) / 9000.0):
		var px := rng.randi_range(0, size - 1)
		var py := rng.randi_range(0, size - 1)
		img.set_pixel(px, py, Color(0.55, 0.47, 0.35, 0.12))
	return img

func _make_ripple(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var lines := 14
	var spacing := float(size) / float(lines)
	var amplitude := spacing * 0.26
	for i in lines:
		var base_y := (float(i) + 0.5) * spacing
		var k := 2 + (i % 3)
		var phase := float(i) * 0.9
		var strength := 0.06 + 0.03 * float(i % 2)
		for x in size:
			var t := float(x) / float(size)
			var y := base_y + sin(TAU * float(k) * t + phase) * amplitude
			var py := posmod(int(round(y)), size)
			img.set_pixel(x, py, Color(0.51, 0.61, 0.57, strength))
			var py2 := posmod(py + 1, size)
			var prev := img.get_pixel(x, py2)
			img.set_pixel(x, py2, Color(0.51, 0.61, 0.57, minf(0.05, prev.a + strength * 0.35)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7004
	for i in 60:
		var cx := rng.randf() * float(size)
		var cy := rng.randf() * float(size)
		var r := 6.0 + rng.randf() * 22.0
		for s in 10:
			var a0 := TAU * float(s) / 10.0
			var a1 := TAU * float(s + 1) / 10.0
			var p0 := Vector2(cx + cos(a0) * r, cy + sin(a0) * r * 0.45)
			var p1 := Vector2(cx + cos(a1) * r, cy + sin(a1) * r * 0.45)
			for t in 6:
				var f := float(t) / 6.0
				var p := p0.lerp(p1, f)
				var px := posmod(int(round(p.x)), size)
				var py := posmod(int(round(p.y)), size)
				img.set_pixel(px, py, Color(0.51, 0.61, 0.57, 0.045))
	return img

func _seam_score(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var seam_v := 0.0
	var seam_h := 0.0
	var inner := 0.0
	for y in h:
		seam_v += absf(img.get_pixel(0, y).a - img.get_pixel(w - 1, y).a)
	for x in w:
		seam_h += absf(img.get_pixel(x, 0).a - img.get_pixel(x, h - 1).a)
	var mid := int(w / 2)
	for y in h:
		inner += absf(img.get_pixel(mid, y).a - img.get_pixel(mid + 1, y).a)
	return {
		"seam_vertical_avg": seam_v / float(h),
		"seam_horizontal_avg": seam_h / float(w),
		"interior_avg": inner / float(h),
	}

func _tex(path: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))

func _build_textures() -> void:
	for size in [512, 1024]:
		var paper := _make_paper(size)
		var p_path := OUT_PAPER + "paper_texture_%d.png" % size
		paper.save_png(p_path)
		var s1 := _seam_score(paper)
		print("PREVIEW ", p_path, " seam_v=%.6f seam_h=%.6f interior=%.6f" % [s1.seam_vertical_avg, s1.seam_horizontal_avg, s1.interior_avg])
		var ripple := _make_ripple(size)
		var r_path := OUT_RIPPLE + "ripple_texture_%d.png" % size
		ripple.save_png(r_path)
		var s2 := _seam_score(ripple)
		print("PREVIEW ", r_path, " seam_v=%.6f seam_h=%.6f interior=%.6f" % [s2.seam_vertical_avg, s2.seam_horizontal_avg, s2.interior_avg])
	await process_frame

func _build_vole_sheet() -> void:
	var grid := PreviewDrawer.new()
	grid.mode = "sheet"
	await _render(grid, 1269, 1240, OUT_BIO + "vole_sheet_preview_1269x1240.png")
	var sheet := PreviewDrawer.new()
	sheet.mode = "design"
	await _render(sheet, 1400, 1470, OUT_BIO + "vole_design_sheet.png")

func _build_vole_compare() -> void:
	var drawer := PreviewDrawer.new()
	drawer.mode = "compare"
	drawer.squirrel_tex = _tex("res://assets/squirrel/squirrel_sheet.png")
	drawer.hare_tex = _tex("res://assets/hare/hare_sheet_candidate_v1.png")
	await _render(drawer, 1500, 980, OUT_BIO + "vole_style_check.png")

func _build_tiling_check() -> void:
	var drawer := PreviewDrawer.new()
	drawer.mode = "tiling"
	drawer.paper_tex = _tex(OUT_PAPER + "paper_texture_512.png")
	drawer.ripple_tex = _tex(OUT_RIPPLE + "ripple_texture_512.png")
	await _render(drawer, 2200, 1240, OUT_PAPER + "tiling_check.png")

func _build_in_game_compare() -> void:
	var drawer := PreviewDrawer.new()
	drawer.mode = "ingame"
	drawer.shot_tex = _tex("res://docs/screenshots/pr10-clear-before.png")
	drawer.paper_tex = _tex(OUT_PAPER + "paper_texture_512.png")
	drawer.ripple_tex = _tex(OUT_RIPPLE + "ripple_texture_512.png")
	await _render(drawer, 2630, 1010, OUT_PAPER + "texture_in_game_compare.png")
