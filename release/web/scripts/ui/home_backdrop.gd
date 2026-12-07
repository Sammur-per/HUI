class_name HomeBackdrop
extends Control

var settings: Dictionary
var elapsed := 0.0
var show_ripple := true
var leaves := PackedVector2Array()
var _focused := true

func configure(value: Dictionary) -> void:
	settings = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaves.resize(int(settings.leaf_count))
	for index in leaves.size():
		leaves[index] = Vector2(fmod(index * 193.7 + 71, 1280), fmod(index * 139.3, 720))

func _process(delta: float) -> void:
	if not visible or settings.is_empty() or not _focused:
		return
	elapsed += delta
	for index in leaves.size():
		var point := leaves[index]
		point.x = fposmod(point.x + delta * settings.leaf_speed * 0.35, size.x + 40)
		point.y = fposmod(point.y + delta * settings.leaf_speed * (0.7 + index * 0.04), size.y + 40)
		leaves[index] = point
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#F1E6CE"))
	for index in 65:
		var point := Vector2(fposmod(index * 137.31, size.x), fposmod(index * 79.91, size.y))
		draw_line(point, point + Vector2(4, -1), Color(Color("#B8AE90"), 0.15), 1, true)
	if show_ripple:
		draw_set_transform(Vector2(size.x * 0.19, size.y * 0.4), 0, Vector2(1, 0.42))
		for index in 5:
			var radius := 72 + index * 32 + sin(elapsed * settings.get("ripple_speed", 0.16) + index * 0.4) * 6
			draw_arc(Vector2.ZERO, radius, 0.1, TAU, 80, Color(Color("#819B91"), 0.16), 1.3, true)
	draw_set_transform(Vector2.ZERO)
	for index in leaves.size():
		var point := leaves[index] - Vector2(20, 20)
		draw_set_transform(point, sin(elapsed * 0.4 + index) * 0.5, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(0, -9), Vector2(5, 0), Vector2(0, 8)]), Color(Color("#B77D55"), 0.18))
		draw_line(Vector2(0, -5), Vector2(0, 7), Color(Color("#9A8865"), 0.2), 1, true)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true
