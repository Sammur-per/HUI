class_name ChapterStyle
extends RefCounted

static func paper() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f1e6ce")
	style.border_color = Color("#a4ad91")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style

static func label(font_size: int, color := Color("#314c4a")) -> Label:
	var result := Label.new()
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return result
