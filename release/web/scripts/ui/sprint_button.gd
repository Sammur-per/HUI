class_name SprintButton
extends Control

var held := false
var finger := -1
var center := Vector2.ZERO
var radius: float
var margin: float
var keyboard_feedback := false

func show_keyboard_press(pressed: bool) -> void:
	if keyboard_feedback != pressed:
		keyboard_feedback = pressed
		queue_redraw()

func configure(tuning: Dictionary) -> void:
	radius = tuning.sprint_button_size / 2.0
	margin = tuning.sprint_button_margin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var viewport_size := get_viewport_rect().size
	var inset_right := 0.0
	var inset_bottom := 0.0
	if OS.has_feature("android") and screen.x > 0 and screen.y > 0:
		inset_right = maxf(maxf(0, safe.position.x), maxf(0, screen.x - safe.end.x)) * viewport_size.x / screen.x
		inset_bottom = maxf(0, screen.y - safe.end.y) * viewport_size.y / screen.y
	center = viewport_size - Vector2(inset_right + margin + radius, inset_bottom + margin + radius)
	clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		clear()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and finger == -1 and event.position.distance_to(center) <= radius:
			finger = event.index
			held = true
			queue_redraw()
		elif not event.pressed and event.index == finger:
			clear()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		if event.pressed and event.position.distance_to(center) <= radius:
			held = true
			queue_redraw()
		elif not event.pressed:
			clear()

func clear() -> void:
	finger = -1
	held = false
	keyboard_feedback = false
	queue_redraw()

func _draw() -> void:
	var pressed := held or keyboard_feedback
	var press_scale := 0.9 if pressed else 1.0
	draw_set_transform(center, 0, Vector2.ONE * press_scale)
	var paper := Color("#d5c599") if pressed else Color(Color("#f1e6ce"), 0.88)
	draw_circle(Vector2.ZERO, radius, paper)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(Color("#314c4a"), 0.65), 2, true)
	draw_arc(Vector2.ZERO, radius - 6, 0, TAU, 64, Color(Color("#a4ad91"), 0.7), 1, true)
	# Three hand-drawn wind strokes point forward; the control needs no text label.
	for index in 3:
		var y := (index - 1) * 12.0
		var points := PackedVector2Array([Vector2(-19, y + 3), Vector2(-4, y + 3), Vector2(8, y - 3), Vector2(17, y - 3)])
		draw_polyline(points, Color("#8f654c") if pressed else Color("#b77d55"), 3, true)
		draw_line(Vector2(12, y - 8), Vector2(18, y - 3), Color("#8f654c") if pressed else Color("#b77d55"), 2, true)
