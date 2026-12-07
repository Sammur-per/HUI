class_name DiscoveryNote
extends Control

var active_id := ""
var _queue: Array[String] = []
var _accepted: Dictionary = {}
var _elapsed := 0.0
var _focused := true
var _settings: Dictionary
var _world: Node
var _paper := Panel.new()
var _badge: Label
var _text: Label

func configure(settings: Dictionary, world_state: Node) -> void:
	_settings = settings
	_world = world_state
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_theme_stylebox_override("panel", ChapterStyle.paper())
	add_child(_paper)
	_badge = ChapterStyle.label(int(settings.badge_font_size), Color("#8f654c"))
	_badge.text = "发现"
	_paper.add_child(_badge)
	_text = ChapterStyle.label(int(settings.font_size))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_paper.add_child(_text)
	_world.fact_discovered.connect(enqueue)
	_world.state_replaced.connect(reset)
	get_viewport().size_changed.connect(_layout)
	_layout()
	reset()

func enqueue(id: String) -> void:
	if _accepted.has(id) or not id in _world.get_discovered_facts() or _world.get_fact(id).is_empty():
		return
	_accepted[id] = true
	_queue.append(id)
	if active_id.is_empty():
		_start_next()

func reset() -> void:
	_queue.clear()
	_accepted.clear()
	active_id = ""
	_elapsed = 0
	_paper.modulate.a = 0
	hide()

func _start_next() -> void:
	if _queue.is_empty():
		active_id = ""
		hide()
		return
	active_id = _queue.pop_front()
	_text.text = _world.get_fact(active_id).text
	_elapsed = 0
	_paper.modulate.a = 0
	_layout()
	show()

func _layout() -> void:
	if _settings.is_empty():
		return
	var viewport := get_viewport_rect().size
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	if OS.has_feature("android") and screen.x > 0 and screen.y > 0:
		left = maxf(0, safe.position.x) * viewport.x / screen.x
		right = maxf(0, screen.x - safe.end.x) * viewport.x / screen.x
		top = maxf(0, safe.position.y) * viewport.y / screen.y
	size = viewport
	var width: float = minf(_settings.width, viewport.x - left - right - _settings.margin_right * 2)
	var padding: float = _settings.padding
	var body_width: float = width - _settings.badge_width - padding * 3
	var rows := maxi(1, ceili(_text.text.length() * float(_settings.font_size) / body_width))
	var height: float = maxf(_settings.min_height, rows * _settings.font_size * 1.5 + padding * 2)
	_paper.size = Vector2(width, height)
	_paper.position = Vector2(viewport.x - right - _settings.margin_right - width, top + _settings.top)
	_badge.position = Vector2(padding, padding)
	_badge.size = Vector2(_settings.badge_width, height - padding * 2)
	_text.position = Vector2(_settings.badge_width + padding * 2, padding)
	_text.size = Vector2(body_width, height - padding * 2)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true

func _process(delta: float) -> void:
	if active_id.is_empty() or not _focused:
		return
	_elapsed += delta
	var fade_in: float = _settings.fade_in_seconds
	var fade_start: float = fade_in + _settings.hold_seconds
	var total: float = fade_start + _settings.fade_out_seconds
	if _elapsed < fade_in:
		_paper.modulate.a = smoothstep(0, fade_in, _elapsed)
	elif _elapsed < fade_start:
		_paper.modulate.a = 1
	else:
		_paper.modulate.a = 1 - smoothstep(fade_start, total, _elapsed)
	if _elapsed >= total:
		_start_next()
