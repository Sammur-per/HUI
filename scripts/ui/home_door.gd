extends Control

# M7 "万物之门" (Door of All Things) — home prototype.
# Standalone scene: it never replaces the production home (scenes/app.tscn) and
# never writes saves. Departing hands off to the existing AppShell untouched.

const PAPER := Color("#F1E6CE")
const INK := Color("#314C4A")
const MOSS := Color("#A4AD91")
const CLAY := Color("#B77D55")
const GOLD := Color("#D5A44C")
const SHELL_SCENE := "res://scenes/app.tscn"

@onready var paper: ColorRect = $Paper
@onready var paper_tex: TextureRect = $PaperTex
@onready var ripple_tex: TextureRect = $RippleTex
@onready var ring_layer: Control = $RingLayer
@onready var door: Control = $RingLayer/Door
@onready var far: TextureRect = $RingLayer/Door/Far
@onready var mist: TextureRect = $RingLayer/Door/Mist
@onready var mid_layer: TextureRect = $RingLayer/Door/Mid
@onready var canopy: TextureRect = $RingLayer/Door/Canopy
@onready var near: TextureRect = $RingLayer/Door/Near
@onready var fore: TextureRect = $RingLayer/Door/Fore
@onready var ring: TextureRect = $RingLayer/Door/Ring
@onready var light: TextureRect = $RingLayer/Door/Light
@onready var fade: ColorRect = $Fade

var words: Dictionary = {}
var facts_total := 0
var facts_found := 0
var saved_ok := false

var brand_title: Label
var brand_slogan: Label
var cta_primary: Button
var cta_secondary: Button
var cta_line: ColorRect
var footer_root: Control
var profile_chip: Button
var toast_label: Label

var _ring_center := Vector2.ZERO
var _tall := false
var _leaving := false
var _breath: Array[Tween] = []
var _toast_tween: Tween

# capture harness sets this to false so the transition can be photographed
var handoff := true

func _ready() -> void:
	_apply_scale_policy()
	words = HomeData.text()
	var profile := get_node_or_null("/root/ProfileService")
	var saves := get_node_or_null("/root/SaveService")
	if profile != null:
		facts_found = profile.data.collected_facts.size()
		facts_total = FactsData.load_all().facts.size()
	if saves != null:
		saved_ok = saves.peek_save().ok
	_build()
	_layout()
	print("HUI_DOOR_READY viewport=", get_viewport_rect().size, " saved=", saved_ok)
	get_viewport().size_changed.connect(_layout)
	_start_breathing()

# ---------------------------------------------------------------- view policy

func _apply_scale_policy() -> void:
	# The project ships a 1280x720 landscape base. A phone in portrait needs a
	# portrait logical space, so the prototype overrides the window content scale
	# at runtime only; the project file and the production scenes are untouched.
	# When the scene renders inside a SubViewport (capture harness) it already has
	# the exact logical size it wants, so the window policy is left alone.
	if get_viewport() != get_tree().root:
		return
	var window := get_tree().root
	var size := DisplayServer.window_get_size()
	if size.y > size.x:
		window.content_scale_size = Vector2i(720, 1280)
	else:
		window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func _restore_scale_policy() -> void:
	if not is_inside_tree() or get_viewport() != get_tree().root:
		return
	var window := get_tree().root
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

# ---------------------------------------------------------------- construction

func _build() -> void:
	# EXPAND_IGNORE_SIZE lets these rects take the size the layout computes instead
	# of being clamped up to the source texture size.
	for tex in [far, mist, mid_layer, canopy, near, fore, ring, light, paper_tex, ripple_tex]:
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for tex in [far, mist, mid_layer, canopy, near, fore, ring, light]:
		tex.stretch_mode = TextureRect.STRETCH_SCALE
	paper_tex.stretch_mode = TextureRect.STRETCH_TILE
	ripple_tex.stretch_mode = TextureRect.STRETCH_TILE
	for tex in [mist, canopy, near, fore]:
		tex.pivot_offset = tex.size * 0.5
	ring_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	brand_title = _label(words.get("home_title", "洄") + "  HUI", 76, Color(INK, 0.94))
	brand_slogan = _label(words.get("slogan", "历万物之生，见天地之广"), 17, Color(INK, 0.55))

	cta_primary = _text_button(
		words.get("door_continue", "继续旅程") if saved_ok else words.get("door_start", "开启旅程"),
		30, Color(INK, 0.95))
	cta_primary.pressed.connect(_on_primary)
	add_child(cta_primary)
	cta_line = ColorRect.new()
	cta_line.color = Color(MOSS, 0.55)
	cta_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cta_line)

	cta_secondary = _text_button(words.get("door_new", "开启新旅程"), 17, Color(INK, 0.48))
	cta_secondary.pressed.connect(_on_secondary)
	cta_secondary.visible = saved_ok
	add_child(cta_secondary)

	footer_root = HBoxContainer.new()
	footer_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_root.add_theme_constant_override("separation", 0)
	add_child(footer_root)
	var labels := [
		words.get("explore", "探索"),
		words.get("my_journey", "我的旅程"),
		words.get("knowledge_shelf", "知识收藏"),
	]
	for i in labels.size():
		var item := _text_button(labels[i], 16, Color(INK, 0.50))
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size = Vector2(0, 48)
		item.pressed.connect(_on_footer.bind(i))
		footer_root.add_child(item)

	profile_chip = _text_button(_profile_text(), 16, Color(INK, 0.55))
	profile_chip.pressed.connect(_on_profile)
	add_child(profile_chip)

	toast_label = _label("", 16, Color(INK, 0.72))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0

func _profile_text() -> String:
	var profile := get_node_or_null("/root/ProfileService")
	if profile == null:
		return words.get("profile", "个人中心")
	return str(profile.data.nickname)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label

func _text_button(text: String, font_size: int, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxEmpty.new()
		style.content_margin_left = 6
		style.content_margin_right = 6
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", Color(color, minf(1.0, color.a + 0.25)))
	button.add_theme_color_override("font_pressed_color", Color(color, minf(1.0, color.a + 0.35)))
	button.add_theme_color_override("font_focus_color", color)
	button.add_theme_color_override("font_disabled_color", Color(color, 0.3))
	button.button_down.connect(_press_feedback.bind(button, true))
	button.button_up.connect(_press_feedback.bind(button, false))
	return button

func _press_feedback(button: Button, down: bool) -> void:
	if _leaving:
		return
	button.pivot_offset = button.size * 0.5
	var tw := create_tween()
	tw.tween_property(button, "scale", Vector2.ONE * (1.05 if down else 1.0), 0.10)
	if button == cta_primary:
		cta_line.color = Color(MOSS, 0.95 if down else 0.55)

# ---------------------------------------------------------------- layout

func _safe_rect() -> Rect2:
	var viewport := get_viewport_rect().size
	if not OS.has_feature("android"):
		return Rect2(Vector2.ZERO, viewport)
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or safe.size.x <= 0:
		return Rect2(Vector2.ZERO, viewport)
	var ratio := viewport / screen
	return Rect2(Vector2(safe.position) * ratio, Vector2(safe.size) * ratio).intersection(Rect2(Vector2.ZERO, viewport))

func _layout() -> void:
	if not is_instance_valid(ring):
		return
	var vp := get_viewport_rect().size
	var safe := _safe_rect()
	_tall = vp.y > vp.x * 1.06
	var margin: float = 40.0 if _tall else 56.0
	var left: float = safe.position.x + margin
	var top: float = safe.position.y + margin
	var right: float = safe.end.x - margin
	var bottom: float = safe.end.y - margin

	paper.position = Vector2.ZERO
	paper.size = vp
	paper_tex.position = Vector2.ZERO
	paper_tex.size = vp
	fade.position = Vector2.ZERO
	fade.size = vp
	ripple_tex.position = Vector2(-32, vp.y * 0.72)
	ripple_tex.size = Vector2(vp.x + 64, vp.y * 0.32)
	ring_layer.size = vp

	if _tall:
		var ring_d: float = minf(vp.x - margin * 2.0, vp.y * 0.42)
		_ring_center = Vector2(vp.x * 0.5, vp.y * 0.47)
		_place_ring(ring_d)
		var col_w: float = vp.x - margin * 2.0
		_fit(brand_title, Vector2(left, top), Vector2(col_w, 96), 74)
		_fit(brand_slogan, Vector2(left, top + 92), Vector2(col_w, 32), 17)
		var cta_y: float = minf(_ring_center.y + ring_d * 0.5 + 54.0, bottom - 210.0)
		_fit(cta_primary, Vector2(left, cta_y), Vector2(col_w, 60), 29)
		cta_line.position = Vector2(vp.x * 0.5 - 38.0, cta_y + 52.0)
		cta_line.size = Vector2(76, 1.4)
		_fit(cta_secondary, Vector2(left, cta_y + 58), Vector2(col_w, 48), 17)
		_layout_footer(Vector2(left, bottom - 64.0), col_w)
	else:
		var ring_d: float = minf(vp.x * 0.38, vp.y * 0.68)
		_ring_center = Vector2(safe.position.x + margin + ring_d * 0.5 + vp.x * 0.02, vp.y * 0.52)
		_place_ring(ring_d)
		var x0: float = _ring_center.x + ring_d * 0.5 + vp.x * 0.06
		var col_w: float = right - x0
		_fit(brand_title, Vector2(x0, top + 10), Vector2(col_w, 92), 62)
		_fit(brand_slogan, Vector2(x0, top + 96), Vector2(col_w, 32), 16)
		_fit(cta_primary, Vector2(x0, top + 150), Vector2(col_w, 60), 28)
		cta_line.position = Vector2(x0 + col_w * 0.5 - 34.0, top + 200)
		cta_line.size = Vector2(68, 1.4)
		_fit(cta_secondary, Vector2(x0, top + 206), Vector2(col_w, 48), 16)
		_layout_footer(Vector2(left, bottom - 64.0), right - left)

	_fit(profile_chip, Vector2(right - 150.0, top - 14.0), Vector2(150, 48), 16)
	toast_label.position = Vector2(left, bottom - 96.0)
	toast_label.size = Vector2(right - left, 28)

func _place_ring(diameter: float) -> void:
	# One group holds every layer, so scaling the Door scales the whole world.
	var size := Vector2(diameter, diameter)
	door.position = _ring_center - size * 0.5
	door.size = size
	door.pivot_offset = size * 0.5
	for tex in [mist, canopy, near, fore]:
		tex.pivot_offset = size * 0.5

func _fit(node: Control, at: Vector2, box: Vector2, font_size: int) -> void:
	node.position = at
	node.size = box
	node.custom_minimum_size = Vector2(0, box.y)
	if node is Label:
		node.add_theme_font_size_override("font_size", font_size)
	elif node is Button:
		node.add_theme_font_size_override("font_size", font_size)

func _layout_footer(at: Vector2, width: float) -> void:
	# HBoxContainer owns the children; only the band itself is positioned here.
	footer_root.position = at
	footer_root.size = Vector2(width, 48)

# ---------------------------------------------------------------- animation

func _start_breathing() -> void:
	# Loop tweens on transforms and alpha only: no per-frame scripts, no redraws.
	var scale_tw := create_tween().set_loops()
	scale_tw.tween_property(door, "scale", Vector2.ONE * 1.014, 4.6).set_trans(Tween.TRANS_SINE)
	scale_tw.tween_property(door, "scale", Vector2.ONE, 4.6).set_trans(Tween.TRANS_SINE)
	_breath.append(scale_tw)

	# canopy sway: the crowns move, the trunks and ground stay put
	var canopy_tw := create_tween().set_loops()
	canopy_tw.tween_property(canopy, "rotation", deg_to_rad(0.30), 5.8).set_trans(Tween.TRANS_SINE)
	canopy_tw.tween_property(canopy, "rotation", deg_to_rad(-0.30), 5.8).set_trans(Tween.TRANS_SINE)
	_breath.append(canopy_tw)

	# mist thickens and thins, drifting a hair through its own scale
	var mist_tw := create_tween().set_loops()
	mist_tw.tween_property(mist, "modulate:a", 1.0, 7.0).set_trans(Tween.TRANS_SINE)
	mist_tw.tween_property(mist, "modulate:a", 0.55, 7.0).set_trans(Tween.TRANS_SINE)
	_breath.append(mist_tw)
	var mist_drift := create_tween().set_loops()
	mist_drift.tween_property(mist, "scale", Vector2.ONE * 1.018, 11.0).set_trans(Tween.TRANS_SINE)
	mist_drift.tween_property(mist, "scale", Vector2.ONE, 11.0).set_trans(Tween.TRANS_SINE)
	_breath.append(mist_drift)

	# grass wind: a barely-there lean, near and far grass out of phase
	var near_tw := create_tween().set_loops()
	near_tw.tween_property(near, "rotation", deg_to_rad(0.14), 4.6).set_trans(Tween.TRANS_SINE)
	near_tw.tween_property(near, "rotation", deg_to_rad(-0.10), 5.2).set_trans(Tween.TRANS_SINE)
	_breath.append(near_tw)
	var fore_tw := create_tween().set_loops()
	fore_tw.tween_property(fore, "rotation", deg_to_rad(-0.12), 5.0).set_trans(Tween.TRANS_SINE)
	fore_tw.tween_property(fore, "rotation", deg_to_rad(0.09), 4.4).set_trans(Tween.TRANS_SINE)
	_breath.append(fore_tw)

	var light_tw := create_tween().set_loops()
	light_tw.tween_property(light, "modulate:a", 0.66, 3.8).set_trans(Tween.TRANS_SINE)
	light_tw.tween_property(light, "modulate:a", 0.34, 3.8).set_trans(Tween.TRANS_SINE)
	_breath.append(light_tw)

	var sway_tw := create_tween().set_loops()
	sway_tw.tween_property(ring, "rotation", deg_to_rad(0.45), 9.0).set_trans(Tween.TRANS_SINE)
	sway_tw.tween_property(ring, "rotation", deg_to_rad(-0.45), 9.0).set_trans(Tween.TRANS_SINE)
	_breath.append(sway_tw)

func _on_primary() -> void:
	_depart("continue" if saved_ok else "start")

func _on_secondary() -> void:
	_depart("new")

func _on_footer(index: int) -> void:
	match index:
		0:
			_toast("原型：探索入口待设计")
		1:
			_toast("原型：旅程记录仍在现有主页的「洄归记录」")
		_:
			_toast("原型：已收集 %d/%d 张知识卡片" % [facts_found, facts_total])

func _on_profile() -> void:
	var profile := get_node_or_null("/root/ProfileService")
	if profile == null:
		return
	_toast("原型：%s · 已收集 %d/%d" % [profile.data.nickname, facts_found, facts_total])

func _toast(message: String) -> void:
	toast_label.text = message
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)

func _depart(kind: String) -> void:
	if _leaving:
		return
	_leaving = true
	for tw in _breath:
		if tw.is_valid():
			tw.kill()
	for node in [cta_primary, cta_secondary, profile_chip]:
		node.disabled = true
	for item in footer_root.get_children():
		item.disabled = true
	print("HUI_DOOR_DEPART ", kind)
	# the ring opens inward: brand and controls leave first, then the door widens
	var out := create_tween().set_parallel(true)
	out.tween_property(brand_title, "modulate:a", 0.0, 0.22)
	out.tween_property(brand_slogan, "modulate:a", 0.0, 0.22)
	out.tween_property(cta_primary, "modulate:a", 0.0, 0.18)
	out.tween_property(cta_secondary, "modulate:a", 0.0, 0.18)
	out.tween_property(cta_line, "modulate:a", 0.0, 0.18)
	out.tween_property(footer_root, "modulate:a", 0.0, 0.18)
	out.tween_property(profile_chip, "modulate:a", 0.0, 0.18)
	out.tween_property(light, "modulate:a", 1.0, 0.85).set_delay(0.12)
	out.tween_property(light, "scale", Vector2.ONE * 1.20, 0.85).set_delay(0.12).set_trans(Tween.TRANS_SINE)
	out.tween_property(door, "scale", Vector2.ONE * 1.62, 0.80).set_delay(0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	out.tween_property(door, "modulate:a", 0.0, 0.55).set_delay(0.36)
	out.tween_property(fade, "color:a", 1.0, 0.30).set_delay(0.62)
	await out.finished
	_restore_scale_policy()
	if handoff:
		get_tree().change_scene_to_file(SHELL_SCENE)
	else:
		print("HUI_DOOR_DEPART_COMPLETE (capture mode, no scene change)")

func _exit_tree() -> void:
	_restore_scale_policy()
