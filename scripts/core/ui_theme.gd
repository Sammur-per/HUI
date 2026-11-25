extends RefCounted
class_name UITheme

## Design tokens for the whole UI, loaded once from data/ui_theme.json.
## Everything visual reads from here so the product owner can tune numbers in one
## file (and, later, in a running build) without touching layout code.

const PATH := "res://data/ui_theme.json"

static var _data: Dictionary = {}
static var _theme: Theme = null
static var _loaded := false
static var _copy: Dictionary = {}

static func reload() -> void:
	_loaded = false
	_data = {}
	_theme = null

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		push_error("UITheme: missing " + PATH)
		_data = {}
		return
	var text := FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_data = parsed
	else:
		push_error("UITheme: invalid JSON in " + PATH)
		_data = {}

static func data() -> Dictionary:
	_ensure()
	return _data

static func color(key: String, fallback := Color("#3B4A3F")) -> Color:
	_ensure()
	var colors: Dictionary = _data.get("colors", {})
	var value: Variant = colors.get(key)
	if value is String and (value as String).begins_with("#"):
		return Color(value)
	return Color(fallback)

static func world_color(world_id: String) -> Color:
	_ensure()
	var worlds: Dictionary = _data.get("worlds", {})
	var value: Variant = worlds.get(world_id)
	if value is String:
		return Color(value)
	return color("moss")

## 界面整体缩放：20:9 手机上逻辑视口会被拉到 1600 宽，按 1280 设计稿出图会偏小。
## 只缩放界面层（字号/间距/圆角），不动 project.godot 的 stretch，也不影响玩法场景。
static var _scale := 1.0

static func set_scale(factor: float) -> void:
	_scale = clampf(factor, 1.0, 1.4)

static func scale_factor() -> float:
	return _scale

static func size(key: String, fallback := 16) -> int:
	_ensure()
	var sizes: Dictionary = _data.get("sizes", {})
	return int(round(float(sizes.get(key, fallback)) * _scale))

static func radius(key: String, fallback := 12) -> int:
	_ensure()
	var radii: Dictionary = _data.get("radii", {})
	return int(round(float(radii.get(key, fallback)) * _scale))

static func space(key: String, fallback := 16) -> int:
	_ensure()
	var spacing: Dictionary = _data.get("spacing", {})
	return int(round(float(spacing.get(key, fallback)) * _scale))

static func motion(key: String, fallback := 220) -> float:
	_ensure()
	var motion_data: Dictionary = _data.get("motion", {})
	return float(motion_data.get(key, fallback))

static var _reduce_loaded := false
static var _reduce := false

static func reduced_motion() -> bool:
	if not _reduce_loaded:
		_reduce_loaded = true
		var preferences := ConfigFile.new()
		if preferences.load("user://ui_preferences.cfg") == OK:
			_reduce = bool(preferences.get_value("accessibility", "reduced_motion", false))
	return _reduce

static func set_reduced_motion(value: bool) -> void:
	_reduce_loaded = true
	_reduce = value
	var preferences := ConfigFile.new()
	preferences.set_value("accessibility", "reduced_motion", value)
	if preferences.save("user://ui_preferences.cfg") != OK:
		push_warning("无法保存动态效果偏好")

static func seconds(key: String, fallback := 0.22) -> float:
	return 0.001 if reduced_motion() else motion(key, fallback * 1000.0) / 1000.0

## Cubic, ease-out, never bounce — the only easing the UI is allowed to use.
static func ease_in_out(tween: Tween) -> Tween:
	return tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func flat_box(fill: Color, radius_key := "md", border := 0, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	var r := radius(radius_key, 12)
	box.corner_radius_top_left = r
	box.corner_radius_top_right = r
	box.corner_radius_bottom_left = r
	box.corner_radius_bottom_right = r
	if border > 0:
		box.border_width_left = border
		box.border_width_top = border
		box.border_width_right = border
		box.border_width_bottom = border
		box.border_color = border_color
	box.anti_aliasing = true
	return box

## Builds the shared Theme so no control can ever fall back to Godot grey.
static func theme() -> Theme:
	_ensure()
	if _theme != null:
		return _theme
	var built := Theme.new()
	built.default_font_size = size("body", 16)

	built.set_color("font_color", "Label", color("ink", Color("#3B4A3F")))

	var button_normal := flat_box(color("paper_light", Color("#FAF5E9")), "md", 1, color("line", Color("#C9BFA6")))
	var button_hover := flat_box(color("paper", Color("#F3E9D2")), "md", 1, color("moss", Color("#8A9B6E")))
	var button_pressed := flat_box(color("selected", Color("#D5D9BC")), "md", 1, color("moss", Color("#8A9B6E")))
	var button_disabled := flat_box(Color(color("paper_deep", Color("#EADFC4")), 0.5), "md", 1, color("line", Color("#C9BFA6")))
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBoxFlat = button_normal
		match state_name:
			"hover":
				box = button_hover
			"pressed":
				box = button_pressed
			"disabled":
				box = button_disabled
			"focus":
				box = button_hover
		built.set_stylebox(state_name, "Button", box)
	built.set_color("font_color", "Button", color("ink", Color("#3B4A3F")))
	built.set_color("font_pressed_color", "Button", color("ink", Color("#3B4A3F")))
	built.set_color("font_hover_color", "Button", color("ink", Color("#3B4A3F")))
	built.set_color("font_disabled_color", "Button", Color(color("dim", Color("#9A9078")), 0.7))

	built.set_stylebox("panel", "Panel", flat_box(color("paper_light", Color("#FAF5E9")), "lg", 1, color("line", Color("#C9BFA6"))))
	built.set_stylebox("panel", "PanelContainer", flat_box(color("paper_light", Color("#FAF5E9")), "lg", 1, color("line", Color("#C9BFA6"))))

	var input_box := flat_box(color("paper_light", Color("#FAF5E9")), "md", 1, color("line", Color("#C9BFA6")))
	input_box.content_margin_left = 14
	input_box.content_margin_right = 14
	input_box.content_margin_top = 10
	input_box.content_margin_bottom = 10
	built.set_stylebox("normal", "LineEdit", input_box)
	built.set_stylebox("focus", "LineEdit", flat_box(color("paper_light", Color("#FAF5E9")), "md", 1, color("moss", Color("#8A9B6E"))))
	built.set_color("font_color", "LineEdit", color("ink", Color("#3B4A3F")))
	built.set_color("font_placeholder_color", "LineEdit", Color(color("dim", Color("#9A9078")), 0.9))

	built.set_stylebox("background", "ProgressBar", flat_box(color("paper_deep", Color("#EADFC4")), "sm"))
	built.set_stylebox("fill", "ProgressBar", flat_box(color("vermilion", Color("#D9823B")), "sm"))
	_theme = built
	return _theme

static func validate(value: Variant) -> bool:
	if not (value is Dictionary):
		return false
	var dict: Dictionary = value
	for key in ["colors", "sizes", "radii", "spacing", "motion"]:
		if not (dict.get(key) is Dictionary):
			return false
	var colors: Dictionary = dict.get("colors", {})
	for required in ["paper", "ink", "moss", "water", "vermilion"]:
		var entry: Variant = colors.get(required)
		if not (entry is String) or not (entry as String).begins_with("#"):
			return false
	var motion_data: Dictionary = dict.get("motion", {})
	for required_ms in ["nav_ms", "sheet_ms", "press_ms", "enter_cover_ms", "enter_ripple_ms", "return_ripple_ms"]:
		if float(motion_data.get(required_ms, 0)) <= 0.0:
			return false
	if float(motion_data.get("nav_ms", 0)) > 250.0:
		return false
	if float(motion_data.get("sheet_ms", 0)) > 320.0:
		return false
	if float(motion_data.get("press_ms", 0)) > 120.0:
		return false
	return true

static func validate_features(value: Variant) -> bool:
	if not (value is Dictionary):
		return false
	var entries: Variant = (value as Dictionary).get("entries")
	if not (entries is Array) or (entries as Array).is_empty():
		return false
	var seen: Dictionary = {}
	for entry in entries:
		if not (entry is Dictionary):
			return false
		var item: Dictionary = entry
		for field in ["id", "title", "status", "route"]:
			if not (item.get(field) is String) or (item.get(field) as String).is_empty():
				return false
		var status: String = item.get("status")
		if not status in ["ready", "preview", "soon"]:
			return false
		var id: String = item.get("id")
		if seen.has(id):
			return false
		seen[id] = true
	return true

static func copy(authored: String) -> String:
	if _copy.is_empty():
		_copy = HomeData.text().get("brand_terms", {})
	var terms: Dictionary = _copy
	return String(terms.get(authored, authored))

static func title_font() -> Font:
	return preload("res://assets/ui/fonts/NotoSerifSC.ttf")
