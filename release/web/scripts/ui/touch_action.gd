class_name TouchAction
extends Control

signal pressed_start
signal activated
var action_icon:Texture2D
var caption := ""
var round_button := false
var available := true
var breathing := false
var cooldown_fraction := 0.0
var finger := -1
var _mouse := false
var _phase := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if breathing and visible:
		_phase += delta
		queue_redraw()

func clear_touch() -> void:
	finger = -1
	_mouse = false
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		clear_touch()

func _contains(point: Vector2) -> bool:
	if round_button:
		return point.distance_to(global_position + size / 2) <= size.x / 2
	return get_global_rect().has_point(point)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and available and finger == -1 and _contains(event.position):
			finger = event.index
			pressed_start.emit()
			queue_redraw()
		elif not event.pressed and event.index == finger:
			var trigger: bool = not event.canceled and available and _contains(event.position)
			clear_touch()
			if trigger:
				activated.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		if event.pressed and available and _contains(event.position):
			_mouse = true
			pressed_start.emit()
			queue_redraw()
		elif not event.pressed:
			var trigger: bool = _mouse and available and _contains(event.position)
			clear_touch()
			if trigger:
				activated.emit()

func _draw() -> void:
	var center := size / 2
	var pressed := finger >= 0 or _mouse
	var pulse := 1.0 + sin(_phase * 2.2) * 0.025 if breathing else 1.0
	draw_set_transform(center, 0, Vector2.ONE * (0.94 if pressed else pulse))
	var tint := Color("#e0cfaa") if pressed else Color("#f1e6ce")
	var ink := Color("#314c4a") if available else Color("#929983")
	if round_button:
		draw_circle(Vector2.ZERO, size.x / 2, Color(tint, 0.94))
		draw_arc(Vector2.ZERO, size.x / 2, 0, TAU, 64, Color("#a4ad91"), 2, true)
		if cooldown_fraction > 0:
			draw_arc(Vector2.ZERO, size.x / 2 - 5, -PI / 2, -PI / 2 + TAU * cooldown_fraction, 48, Color("#b77d55"), 2, true)
	else:
		draw_style_box(ChapterStyle.paper(), Rect2(-center, size))
	var font := ThemeDB.fallback_font
	var font_size := 28 if round_button else 22
	if action_icon:
		draw_texture_rect(action_icon,Rect2(-center+Vector2(5,(size.y-22)/2),Vector2(22,22)),false,Color.WHITE if available else Color(.7,.7,.7,.6))
		font_size=16
	var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, Vector2(-text_size.x / 2 + (13 if action_icon else 0), font.get_ascent(font_size) - text_size.y / 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
