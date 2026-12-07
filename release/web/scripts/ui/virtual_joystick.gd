class_name HuiJoystick
extends Control

signal session_ended
var direction := Vector2.ZERO
var finger := -1
var mouse_active := false
var radius: float
var knob_radius: float
var deadzone: float
var margin: float
var center := Vector2.ZERO
var knob := Vector2.ZERO

func configure(tuning: Dictionary) -> void:
	radius = tuning.radius
	knob_radius = tuning.knob_radius
	deadzone = tuning.deadzone
	margin = tuning.margin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var viewport_size := get_viewport_rect().size
	var inset_left := 0.0
	var inset_bottom := 0.0
	if OS.has_feature("android") and screen.x > 0 and screen.y > 0:
		inset_left = maxf(maxf(0, safe.position.x), maxf(0, screen.x - safe.end.x)) * viewport_size.x / screen.x
		inset_bottom = maxf(0, screen.y - safe.end.y) * viewport_size.y / screen.y
	center = Vector2(inset_left + margin + radius, viewport_size.y - inset_bottom - margin - radius)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_reset()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and finger == -1 and event.position.distance_to(center) <= radius:
			finger = event.index
			_update_knob(event.position)
		elif not event.pressed and event.index == finger:
			_reset()
	elif event is InputEventScreenDrag and event.index == finger:
		_update_knob(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		if event.pressed and event.position.distance_to(center) <= radius:
			mouse_active = true
			_update_knob(event.position)
		elif not event.pressed and mouse_active and finger==-1:
			_reset()
	elif event is InputEventMouseMotion and mouse_active:
		_update_knob(event.position)

func _update_knob(point: Vector2) -> void:
	knob = (point - center).limit_length(radius)
	var strength := knob.length() / radius
	direction = Vector2.ZERO
	if strength > deadzone:
		direction = knob.normalized() * (strength - deadzone) / (1 - deadzone)
	queue_redraw()

func _reset() -> void:
	var was_active := finger >= 0 or mouse_active
	finger = -1
	mouse_active = false
	knob = Vector2.ZERO
	direction = Vector2.ZERO
	queue_redraw()
	if was_active:
		session_ended.emit()

func _draw() -> void:
	if radius <= 0:
		return
	draw_circle(center, radius, Color(Color("#f1e6ce"), 0.7))
	draw_arc(center, radius, 0, TAU, 80, Color(Color("#314c4a"), 0.48), 2, true)
	draw_arc(center, radius - 7, 0, TAU, 80, Color(Color("#a4ad91"), 0.55), 1, true)
	draw_circle(center + knob, knob_radius, Color(Color("#b77d55"), 0.8))
	draw_arc(center + knob, knob_radius, 0, TAU, 48, Color(Color("#314c4a"), 0.6), 1.5, true)
