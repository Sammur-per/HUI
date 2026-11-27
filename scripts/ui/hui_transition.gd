extends Control

## HuiTransition — the brand motion system. The swirl ripple ("洄") is the core
## motif: irregular concentric water rings with a falling droplet, drawn as vector
## so it scales crisply and needs no shader. Only position / scale / rotation /
## modulate are animated.

signal finished(mode: int)

enum Mode { ENTER, RESUME, EXIT, RETURN }

var _art: Control
var _fade: ColorRect
var _droplet: ColorRect
var _tween: Tween
var _active := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_art = preload("res://scripts/ui/brand_ripple.gd").new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_fade = ColorRect.new()
	_fade.color = UITheme.color("paper")
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	_fade.hide()

func is_active() -> bool:
	return _active

func duration_for(mode: int) -> float:
	match mode:
		Mode.ENTER:
			return UITheme.seconds("enter_ripple_ms", 0.45)
		Mode.RESUME:
			return UITheme.seconds("enter_ripple_ms", 0.45) * 0.6
		Mode.RETURN:
			return UITheme.seconds("return_ripple_ms", 2.1)
		_:
			return UITheme.seconds("nav_ms", 0.22)

func play(mode: int, center := Vector2(-1, -1)) -> void:
	if _active:
		return
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fade.visible = mode == Mode.EXIT
	_art.visible = mode != Mode.EXIT
	var view := get_viewport_rect().size
	var at: Vector2 = center if center.x >= 0.0 else view * 0.5
	var base: float = maxf(view.x, view.y) * 0.5
	_art.position = at - Vector2.ONE * base
	_art.size = Vector2(base, base) * 2.0
	_art.pivot_offset = _art.size * 0.5
	_art.modulate = Color(1, 1, 1, 0.0)
	var span := duration_for(mode)
	_art.scale = Vector2.ONE * 0.24
	_art.rotation = deg_to_rad(-10.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = UITheme.ease_in_out(create_tween().set_parallel(true))
	match mode:
		Mode.EXIT:
			_fade.modulate.a = 1.0
			_tween.tween_property(_fade, "modulate:a", 0.0, span)
		Mode.RETURN:
			# rings gather inward and settle on the droplet
			_art.scale = Vector2.ONE * 1.9
			_art.modulate = Color(1, 1, 1, 0.0)
			_tween.tween_property(_art, "modulate:a", 0.95, span * 0.25)
			_tween.tween_property(_art, "scale", Vector2.ONE * 0.22, span)
			_tween.tween_property(_art, "rotation", 0.0, span)
			_tween.tween_property(_art, "modulate:a", 0.0, span * 0.35).set_delay(span * 0.65)
		_:
			_tween.tween_property(_art, "modulate:a", 0.95, span * 0.35)
			_tween.tween_property(_art, "scale", Vector2.ONE * 1.75, span)
			_tween.tween_property(_art, "rotation", 0.0, span)
			_tween.tween_property(_art, "modulate:a", 0.0, span * 0.4).set_delay(span * 0.6)
	_tween.chain().tween_callback(_done.bind(mode))

func _done(mode: int) -> void:
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit(mode)
