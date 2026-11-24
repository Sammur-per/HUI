extends Control

## HuiTransition — the brand motion system. The swirl ripple ("洄") is the core
## motif: irregular concentric water rings with a falling droplet, drawn as vector
## so it scales crisply and needs no shader. Only position / scale / rotation /
## modulate are animated.

signal finished(mode: int)

enum Mode { ENTER, RESUME, EXIT, RETURN }

var _art: RippleArt
var _droplet: ColorRect
var _tween: Tween
var _active := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_art = RippleArt.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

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
	var view := get_viewport_rect().size
	var at: Vector2 = center if center.x >= 0.0 else view * 0.5
	var base: float = maxf(view.x, view.y) * 0.5
	_art.position = at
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
			# plain fade: no ripple at all, per spec
			_tween.tween_property(_art, "modulate:a", 0.9, span * 0.5)
			_tween.tween_property(_art, "modulate:a", 0.0, span * 0.5)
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

## The swirl itself: 7 irregular rings + a droplet, in the brand palette.
class RippleArt extends Control:
	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.42
		var moss: Color = UITheme.color("moss")
		var paper_light: Color = UITheme.color("paper_light")
		var deep: Color = Color("#31544F")
		var gold: Color = Color("#C9A96A")
		for ring in 7:
			var t := float(ring) / 6.0
			var r := radius * (0.18 + t * 0.82)
			var width := lerpf(16.0, 3.0, t)
			var alpha := lerpf(0.30, 0.10, t)
			var tint: Color = moss
			if ring == 2:
				tint = gold
			elif ring == 4:
				tint = deep
			elif ring % 3 == 0:
				tint = paper_light
			var wobble := 1.0 + 0.045 * sin(t * 9.0)
			for arc_index in 3:
				var start := TAU * (float(arc_index) / 3.0) + t * 1.7 + float(ring) * 0.4
				var span := TAU / 3.0 * 0.72
				draw_arc(center, r * wobble, start, start + span, 40, Color(tint, alpha), width, true)
		# droplet
		var drip := PackedVector2Array([
			center + Vector2(0, -radius * 0.30),
			center + Vector2(radius * 0.075, -radius * 0.16),
			center + Vector2(0, -radius * 0.05),
			center + Vector2(-radius * 0.075, -radius * 0.16),
		])
		draw_colored_polygon(drip, Color(deep, 0.92))
		draw_circle(center + Vector2(0, -radius * 0.17), radius * 0.045, Color(deep, 0.92))
