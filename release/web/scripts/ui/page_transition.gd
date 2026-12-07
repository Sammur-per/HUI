class_name PageTransition
extends Control

var active := false
var amount := 0.0
var duration := 0.6
var _tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func play(change: Callable) -> void:
	if active:
		return
	active = true
	amount = 0
	show()
	_tween = create_tween()
	_tween.tween_method(_set_amount, 0.0, 1.0, duration / 2).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(change)
	_tween.tween_method(_set_amount, 1.0, 0.0, duration / 2).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: active = false; hide())

func _set_amount(value: float) -> void:
	amount = value
	queue_redraw()

func _draw() -> void:
	var width := size.x * amount
	draw_rect(Rect2(0, 0, width, size.y), Color("#F1E6CE"))
	if width > 2:
		draw_rect(Rect2(maxf(0, width - 22), 0, 22, size.y), Color(Color("#A4AD91"), 0.2))
		draw_line(Vector2(width, 0), Vector2(width, size.y), Color("#A4AD91"), 1)
