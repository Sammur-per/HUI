extends RefCounted
class_name UIKit

## Paper component kit. Static factories so every screen builds the same widgets
## from the same tokens (data/ui_theme.json) — no Godot default grey anywhere.

enum Variant { PRIMARY, SECONDARY, TEXT }

static func label(text: String, font_size := 16, ink := true, quiet := false) -> Label:
	var out := Label.new()
	out.text = text
	if font_size >= UITheme.size("section", 20):
		out.add_theme_font_override("font", UITheme.title_font())
	out.add_theme_font_size_override("font_size", font_size)
	var tone: Color = UITheme.color("ink") if ink else UITheme.color("ink_soft")
	if quiet:
		tone = Color(tone, 0.72)
	out.add_theme_color_override("font_color", tone)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out

static func wrap_label(text: String, font_size := 14, tone: Color = Color(0, 0, 0, 0)) -> Label:
	var out := label(text, font_size)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if tone.a > 0.0:
		out.add_theme_color_override("font_color", tone)
	return out

static func button(text: String, variant := Variant.PRIMARY, callback := Callable()) -> Button:
	var out := Button.new()
	out.text = text
	out.focus_mode = Control.FOCUS_NONE
	out.custom_minimum_size = Vector2(0, UITheme.space("touch", 48))
	out.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	out.add_theme_font_size_override("font_size", UITheme.size("body", 16) + 2)
	var ink := UITheme.color("ink")
	var paper := UITheme.color("paper_light")
	var line := UITheme.color("line")
	var accent := UITheme.color("vermilion")
	match variant:
		Variant.PRIMARY:
			out.add_theme_stylebox_override("normal", UITheme.flat_box(accent, "pill"))
			out.add_theme_stylebox_override("hover", UITheme.flat_box(accent.lightened(0.06), "pill"))
			out.add_theme_stylebox_override("pressed", UITheme.flat_box(accent.darkened(0.10), "pill"))
			out.add_theme_color_override("font_color", Color(0.99, 0.97, 0.92))
			out.add_theme_color_override("font_hover_color", Color(0.99, 0.97, 0.92))
			out.add_theme_color_override("font_pressed_color", Color(0.99, 0.97, 0.92))
		Variant.SECONDARY:
			out.add_theme_stylebox_override("normal", UITheme.flat_box(paper, "pill", 1, line))
			out.add_theme_stylebox_override("hover", UITheme.flat_box(UITheme.color("paper"), "pill", 1, UITheme.color("moss")))
			out.add_theme_stylebox_override("pressed", UITheme.flat_box(UITheme.color("selected"), "pill", 1, UITheme.color("moss")))
			out.add_theme_color_override("font_color", ink)
		Variant.TEXT:
			var flat := UITheme.flat_box(Color(0, 0, 0, 0), "pill")
			flat.content_margin_left = 8
			flat.content_margin_right = 8
			out.add_theme_stylebox_override("normal", flat)
			out.add_theme_stylebox_override("hover", UITheme.flat_box(Color(UITheme.color("selected"), 0.45), "pill"))
			out.add_theme_stylebox_override("pressed", UITheme.flat_box(Color(UITheme.color("selected"), 0.75), "pill"))
			out.add_theme_color_override("font_color", Color(ink, 0.86))
	for state_name in ["disabled", "focus"]:
		out.add_theme_stylebox_override(state_name, out.get_theme_stylebox("normal"))
	out.add_theme_color_override("font_disabled_color", Color(UITheme.color("dim"), 0.8))
	out.disabled = false
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := out.get_theme_stylebox(state).duplicate()
		style.content_margin_left = 20
		style.content_margin_right = 20
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		out.add_theme_stylebox_override(state, style)
	if callback.is_valid():
		out.pressed.connect(callback)
	_press_feedback(out)
	return out

## Press feedback must land in the same frame as the tap: no await, no business logic first.
static func _press_feedback(control: BaseButton) -> void:
	control.button_down.connect(func() -> void:
		if not control.is_inside_tree():
			return
		control.pivot_offset = control.size * 0.5
		if control.has_meta("press_tween"):
			var prior: Tween = control.get_meta("press_tween")
			if prior != null and prior.is_valid():
				prior.kill()
		var tw := UITheme.ease_in_out(control.create_tween())
		control.set_meta("press_tween", tw)
		tw.tween_property(control, "scale", Vector2.ONE * UITheme.motion("press_scale", 0.97), UITheme.seconds("press_ms", 0.08))
	)
	control.button_up.connect(func() -> void:
		if not control.is_inside_tree():
			return
		if control.has_meta("press_tween"):
			var prior: Tween = control.get_meta("press_tween")
			if prior != null and prior.is_valid():
				prior.kill()
		var tw := UITheme.ease_in_out(control.create_tween())
		control.set_meta("press_tween", tw)
		tw.tween_property(control, "scale", Vector2.ONE, UITheme.seconds("press_ms", 0.08))
	)

static func card(fill := Color(0, 0, 0, 0), radius_key := "lg", border := true) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", UITheme.flat_box(
		fill if fill.a > 0.0 else UITheme.color("paper_light"), radius_key,
		1 if border else 0, UITheme.color("line")))
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	return out

static func chip(text: String, tint := Color(0, 0, 0, 0), font_size := 12) -> PanelContainer:
	var out := PanelContainer.new()
	var bg: Color = tint if tint.a > 0.0 else Color(UITheme.color("moss"), 0.16)
	var box := UITheme.flat_box(bg, "pill")
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	out.add_theme_stylebox_override("panel", box)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var text_node := label(text, font_size)
	out.add_child(text_node)
	return out

static func progress(value: float, width := 240.0, height := 6.0) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(width, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := ColorRect.new()
	track.color = Color(UITheme.color("ink"), 0.12)
	track.position = Vector2.ZERO
	track.size = Vector2(width, height)
	var fill := ColorRect.new()
	fill.color = UITheme.color("vermilion")
	fill.position = Vector2.ZERO
	fill.size = Vector2(width * clampf(value, 0.0, 1.0), height)
	holder.add_child(track)
	holder.add_child(fill)
	holder.set_meta("fill", fill)
	holder.set_meta("track", track)
	return holder

static func set_progress(holder: Control, value: float) -> void:
	if not is_instance_valid(holder):
		return
	var fill: ColorRect = holder.get_meta("fill")
	var track: ColorRect = holder.get_meta("track")
	if is_instance_valid(fill) and is_instance_valid(track):
		fill.size = Vector2(track.size.x * clampf(value, 0.0, 1.0), track.size.y)

static func rule(color := Color(0, 0, 0, 0), height := 1.0) -> ColorRect:
	var line := ColorRect.new()
	line.color = color if color.a > 0.0 else Color(UITheme.color("line"), 0.8)
	line.custom_minimum_size = Vector2(0, height)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

static func empty_state(title: String, body := "") -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var art := PaperGlyph.new()
	art.icon_id = "book" if title.contains("故事") else "leaf"
	art.ink = UITheme.color("moss")
	art.custom_minimum_size = Vector2(88, 88)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(art)
	var head := label(title, UITheme.size("section", 20), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	if not body.is_empty():
		var sub := wrap_label(body, UITheme.size("body", 16), Color(UITheme.color("ink_soft"), 0.9))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
	return box

## Shared "not yet open" panel: never a blank page.
static func coming_soon(title: String, note: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var ring := VBoxContainer.new()
	ring.add_child(label("洄", 64, true))
	box.add_child(ring)
	var head := label(title, UITheme.size("world_title", 28), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var sub := wrap_label(note, UITheme.size("body", 16), Color(UITheme.color("ink_soft"), 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.custom_minimum_size = Vector2(520, 0)
	box.add_child(sub)
	return box
