extends Control

## Left navigation rail: five entries, a paper indicator that slides between them,
## and vector line icons (uniform 1.6px stroke, round caps) — never Godot defaults.

signal navigate(page: String)

var item_size := Vector2(144, 56)
var _column: VBoxContainer

var _items: Array[Dictionary] = []
var _buttons: Dictionary = {}
var _indicator: Panel
var _current := ""
var _indicator_tween: Tween

func setup(items: Array) -> void:
	item_size = Vector2(UITheme.space("rail", 168) - 24, 56)
	_items.clear()
	for entry in items:
		if entry is Dictionary:
			_items.append(entry)
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	var brand := UIKit.label("洄", 42, true)
	brand.position = Vector2(0, 32)
	brand.size = Vector2(UITheme.space("rail", 96), 64)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(brand)
	var roman := UIKit.label("H U I", 12, false, true)
	roman.position = Vector2(0, 96)
	roman.size = Vector2(UITheme.space("rail", 96), 24)
	roman.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(roman)
	_indicator = Panel.new()
	_indicator.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.color("selected"), "md"))
	_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indicator.size = item_size
	add_child(_indicator)
	var column := VBoxContainer.new()
	_column = column
	column.add_theme_constant_override("separation", 10)
	column.position = Vector2(12, maxf(144, (get_viewport_rect().size.y - 5 * 66) / 2))
	column.size = Vector2(item_size.x, 0)
	add_child(column)
	for item in items:
		var page := String(item.get("page", ""))
		var holder := Control.new()
		holder.custom_minimum_size = item_size
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := NavIcon.new()
		icon.kind = String(item.get("icon", "world"))
		icon.position = Vector2(16, 15)
		icon.size = Vector2(26, 26)
		holder.add_child(icon)
		var caption := UIKit.label(String(item.get("title", "")), UITheme.size("nav", 14))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		caption.position = Vector2(52, 10)
		caption.size = Vector2(item_size.x - 60, 36)
		holder.add_child(caption)
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.custom_minimum_size = item_size
		hit.size = item_size
		var empty := StyleBoxEmpty.new()
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			hit.add_theme_stylebox_override(state_name, empty)
		hit.pressed.connect(_on_item.bind(page))
		holder.add_child(hit)
		column.add_child(holder)
		_buttons[page] = {"holder": holder, "hit": hit, "icon": icon, "caption": caption}
	_column.sort_children.connect(func() -> void:call_deferred("_move_indicator",_current))
	if not resized.is_connected(_layout_nav):resized.connect(_layout_nav)
	select("world")

func select(page: String) -> void:
	_current = page
	for key in _buttons:
		var entry: Dictionary = _buttons[key]
		var active: bool = key == page
		var icon: Control = entry.get("icon")
		var caption: Label = entry.get("caption")
		if is_instance_valid(icon):
			icon.modulate = Color(1, 1, 1, 1.0 if active else 0.55)
		if is_instance_valid(caption):
			caption.add_theme_color_override("font_color",
				UITheme.color("ink") if active else Color(UITheme.color("ink_soft"), 0.75))
	call_deferred("_move_indicator",page)

func _layout_nav() -> void:
	if not is_instance_valid(_column):return
	_column.position.y = maxf(144,(get_viewport_rect().size.y-5*66)/2)
	call_deferred("_move_indicator",_current)

func _move_indicator(page: String) -> void:
	if page != _current:return
	var target: Dictionary = _buttons.get(page, {})
	if target.is_empty():
		return
	var holder: Control = target.get("holder")
	if is_instance_valid(_indicator) and is_instance_valid(holder):
		if _indicator_tween != null and _indicator_tween.is_valid():
			_indicator_tween.kill()
		_indicator_tween = UITheme.ease_in_out(create_tween())
		_indicator_tween.tween_property(_indicator, "position", holder.position + _column.position,
			UITheme.seconds("nav_ms", 0.22))

func _on_item(page: String) -> void:
	navigate.emit(page)

## Small vector icon set. One stroke width, round caps, 26x26 box.
class NavIcon extends Control:
	var kind := "world"

	func _draw() -> void:
		var ink: Color = UITheme.color("ink")
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		draw_set_transform(c, 0.0, Vector2.ONE)
		match kind:
			"world":
				draw_circle(Vector2.ZERO, 10.5, Color(0, 0, 0, 0))
				draw_arc(Vector2.ZERO, 10.5, 0.0, TAU, 40, ink, 1.6, true)
				draw_arc(Vector2(0, -3.4), 9.6, PI * 0.12, PI * 0.88, 24, ink, 1.4, true)
				draw_arc(Vector2(0, 3.4), 9.6, PI * 1.12, PI * 1.88, 24, ink, 1.4, true)
				draw_line(Vector2(-10.5, 0), Vector2(10.5, 0), ink, 1.4, true)
			"create":
				draw_line(Vector2(0, 10), Vector2(0, -1), ink, 1.6, true)
				draw_colored_polygon(PackedVector2Array([Vector2(0, -1), Vector2(-8.5, -6.5), Vector2(-8.5, -1), Vector2(0, 2)]), Color(ink, 0.16))
				draw_polyline(PackedVector2Array([Vector2(0, -1), Vector2(-8.5, -6.5)]), ink, 1.6, true)
				draw_polyline(PackedVector2Array([Vector2(0, -1), Vector2(-8.5, -1)]), ink, 1.6, true)
				draw_colored_polygon(PackedVector2Array([Vector2(0, -2), Vector2(8.5, -8.5), Vector2(8.5, -3), Vector2(0, 1.5)]), Color(ink, 0.16))
				draw_polyline(PackedVector2Array([Vector2(0, -2), Vector2(8.5, -8.5)]), ink, 1.6, true)
				draw_polyline(PackedVector2Array([Vector2(0, -2), Vector2(8.5, -3)]), ink, 1.6, true)
			"codex":
				draw_rect(Rect2(-9, -8, 18, 16), ink, false, 1.6)
				draw_line(Vector2(-4.5, -8), Vector2(-4.5, 8), ink, 1.4, true)
				draw_line(Vector2(-7, 0), Vector2(-1.5, 0), ink, 1.2, true)
				draw_line(Vector2(1.5, -4), Vector2(6.5, -4), ink, 1.2, true)
				draw_line(Vector2(1.5, 0.5), Vector2(6.5, 0.5), ink, 1.2, true)
			"journal":
				draw_polyline(PackedVector2Array([Vector2(-10, -7), Vector2(-2.5, -8.5), Vector2(-2.5, 8), Vector2(-10, 9), Vector2(-10, -7)]), ink, 1.5, true)
				draw_polyline(PackedVector2Array([Vector2(10, -7), Vector2(2.5, -8.5), Vector2(2.5, 8), Vector2(10, 9), Vector2(10, -7)]), ink, 1.5, true)
				draw_line(Vector2(0, -8), Vector2(0, 8.5), ink, 1.2, true)
			_:
				draw_arc(Vector2(0, -4), 4.6, 0.0, TAU, 20, ink, 1.6, true)
				draw_arc(Vector2(0, 11), 9.5, PI * 1.15, PI * 1.85, 24, ink, 1.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
