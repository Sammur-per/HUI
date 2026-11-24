extends Control

## 洄归仪式 — the ending everyone shares. Water rings gather inward to the droplet,
## then the closing words appear. RETURN only ever runs from a real journey
## completion (or the debug preview), never from a normal exit.

signal dismissed
signal journal_requested

const TITLE := "洄归"
const BODY := "欢迎归来，洄客。"
const CLOSING := "万物各有其生，而归途皆为洄。"

var _art: Control
var _title: Label
var _body: Label
var _closing: Label
var _action: Button
var _tween: Tween
var _drop: PaperGlyph
var _drop_tween: Tween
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
	_art = preload("res://scripts/ui/brand_ripple.gd").new()
	_art.ritual = true
	_art.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_drop = PaperGlyph.new()
	_drop.icon_id = "drop"
	_drop.ink = Color("#31544F")
	_drop.modulate.a = 0
	add_child(_drop)
	_title = UIKit.label(TITLE, 54, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body = UIKit.label(BODY, UITheme.size("body", 16) + 2, false)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_closing = UIKit.label(CLOSING, UITheme.size("section", 20), true)
	_closing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action = UIKit.button(UITheme.copy("翻阅这段生命的手记"), UIKit.Variant.PRIMARY, _on_journal)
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
	_drop.modulate.a = 0.0
	for node in [_title, _body, _closing, _action]:
		node.modulate = Color(1, 1, 1, 0.0)
	var span := UITheme.seconds("return_ripple_ms", 2.1)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = UITheme.ease_in_out(create_tween())
	_art.pivot_offset = _art.size * Vector2(0.5, 0.29)
	_tween.tween_property(_art, "scale", Vector2.ONE * 0.1, span)
	var hold := UITheme.seconds("return_hold_ms", 0.9)
	if _drop_tween != null and _drop_tween.is_valid():
		_drop_tween.kill()
	_drop_tween = UITheme.ease_in_out(create_tween())
	_drop_tween.tween_interval(span * 0.72)
	_drop_tween.tween_property(_drop, "modulate:a", 1.0, span * 0.28)
	_drop_tween.parallel().tween_property(_art, "modulate:a", 0.0, span * 0.28)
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
	_drop.position = Vector2(view.x / 2 - 32, view.y * 0.29 - 40)
	_drop.size = Vector2(64, 80)
	# 水纹在上、文字在下，互不遮挡
	_title.position = Vector2(0, view.y * 0.48)
	_title.size = Vector2(view.x, 74)
	_body.position = Vector2(0, view.y * 0.48 + 86.0)
	_body.size = Vector2(view.x, 76)
	_closing.position = Vector2(0, view.y * 0.48 + 168.0)
	_closing.size = Vector2(view.x, 28)
	var action_width := 320.0
	_action.position = Vector2(view.x * 0.5 - action_width * 0.5, view.y * 0.48 + 226.0)
	_action.size = Vector2(action_width, UITheme.space("touch", 48))
	_action.pivot_offset = _action.size * 0.5
