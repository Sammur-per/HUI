extends Control

## 洄归仪式 — the ending everyone shares. Water rings gather inward to the droplet,
## then the closing words appear. RETURN only ever runs from a real journey
## completion (or the debug preview), never from a normal exit.

signal dismissed
signal journal_requested

const TITLE := "洄归"
const BODY := "你回到了自己的世界。\n而世界，在你眼中已不再相同。"
const CLOSING := "万物各有其生，而归宿皆为洄。"

var _art: RitualArt
var _title: Label
var _body: Label
var _closing: Label
var _action: Button
var _tween: Tween
var _world_id := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 显式定位：隐形节点不参与布局，用锚点铺满会得到 0 尺寸并触发尺寸告警
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := ColorRect.new()
	paper.color = UITheme.color("paper")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	_art = RitualArt.new()
	_art.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_title = UIKit.label(TITLE, 54, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body = UIKit.label(BODY, UITheme.size("body", 16) + 2, false)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_closing = UIKit.label(CLOSING, UITheme.size("caption", 13), false, true)
	_closing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action = UIKit.button("翻阅这段生命的手记", UIKit.Variant.PRIMARY, _on_journal)
	for node in [_title, _body, _closing, _action]:
		node.modulate = Color(1, 1, 1, 0.0)
		add_child(node)
	_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()

func is_open() -> bool:
	return visible

func show_ritual(world_id := "") -> void:
	_world_id = world_id
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_layout()
	_art.modulate = Color(1, 1, 1, 1)
	_art.scale = Vector2.ONE
	for node in [_title, _body, _closing, _action]:
		node.modulate = Color(1, 1, 1, 0.0)
	var span := UITheme.seconds("return_ripple_ms", 2.1)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = UITheme.ease_in_out(create_tween())
	_tween.tween_property(_art, "gather", 1.0, span)
	var hold := UITheme.seconds("return_hold_ms", 0.9)
	_tween.tween_callback(func() -> void: _reveal())
	_tween.tween_interval(hold)
	_tween.tween_property(_action, "modulate:a", 1.0, 0.35)

func _reveal() -> void:
	var tw := UITheme.ease_in_out(create_tween().set_parallel(true))
	for node in [_title, _body, _closing]:
		tw.tween_property(node, "modulate:a", 1.0, 0.5)

func dismiss() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dismissed.emit()

func _on_journal() -> void:
	journal_requested.emit()
	dismiss()

func _layout() -> void:
	# 隐形页面不参与布局，必须自己铺满，否则 size 为 0 什么也画不出来
	var view := get_viewport_rect().size
	position = Vector2.ZERO
	size = view
	if is_instance_valid(_art):
		_art.position = Vector2.ZERO
		_art.size = view
	# 水纹在上、文字在下，互不遮挡
	_title.position = Vector2(0, view.y * 0.54)
	_title.size = Vector2(view.x, 74)
	_body.position = Vector2(0, view.y * 0.54 + 86.0)
	_body.size = Vector2(view.x, 76)
	_closing.position = Vector2(0, view.y * 0.54 + 168.0)
	_closing.size = Vector2(view.x, 28)
	var action_width := 320.0
	_action.position = Vector2(view.x * 0.5 - action_width * 0.5, view.y * 0.54 + 226.0)
	_action.size = Vector2(action_width, UITheme.space("touch", 48))
	_action.pivot_offset = _action.size * 0.5



## Rings gather inward as `gather` goes 0 → 1, ending on the droplet.
class RitualArt extends Control:
	var gather := 0.0:
		set(value):
			gather = value
			queue_redraw()

	func _draw() -> void:
		var center := size * Vector2(0.5, 0.30)
		var radius := minf(size.x, size.y) * 0.30
		var moss: Color = UITheme.color("moss")
		var deep: Color = Color("#31544F")
		var gold: Color = Color("#C9A96A")
		var shrink: float = lerpf(1.0, 0.10, clampf(gather, 0.0, 1.0))
		var fade: float = clampf(gather * 1.6, 0.0, 1.0)
		for ring in 7:
			var t := float(ring) / 6.0
			var r := radius * (0.18 + t * 0.82) * shrink
			var width := lerpf(16.0, 3.0, t) * lerpf(1.0, 2.4, gather)
			var alpha := lerpf(0.30, 0.10, t) * (1.0 - fade * 0.72)
			var tint: Color = moss
			if ring == 2:
				tint = gold
			elif ring == 4:
				tint = deep
			for arc_index in 3:
				var start := TAU * (float(arc_index) / 3.0) + t * 1.7 + float(ring) * 0.4 + gather * 2.2
				var span := TAU / 3.0 * 0.72
				draw_arc(center, maxf(1.0, r), start, start + span, 40, Color(tint, alpha), maxf(0.5, width), true)
		var drop_size := radius * lerpf(0.075, 0.16, gather)
		var drip := PackedVector2Array([
			center + Vector2(0, -drop_size * 2.4),
			center + Vector2(drop_size, -drop_size * 1.1),
			center + Vector2(0, -drop_size * 0.2),
			center + Vector2(-drop_size, -drop_size * 1.1),
		])
		draw_colored_polygon(drip, Color(deep, clampf(0.5 + gather * 0.5, 0.0, 1.0)))
		draw_circle(center + Vector2(0, -drop_size * 1.2), drop_size * 0.55, Color(deep, clampf(0.5 + gather * 0.5, 0.0, 1.0)))
