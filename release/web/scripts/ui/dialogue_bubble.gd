class_name DialogueBubble
extends Control

signal finished
var active := false
var anchor: Node2D
var _label: Label
var _panel: Panel
var _elapsed := 0.0
var _settings: Dictionary
var _hold_seconds := 3.0
var _focused := true
var anchor_offset := Vector2.ZERO

func configure(settings: Dictionary) -> void:
	_settings = settings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", ChapterStyle.paper())
	_panel.size = Vector2(350, 82)
	add_child(_panel)
	_label = ChapterStyle.label(int(settings.dialogue_font_size))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.position = Vector2(16, 10)
	_label.size = _panel.size - Vector2(32, 20)
	_panel.add_child(_label)
	hide()

func speak(dialogue: Dictionary, source: Node2D) -> void:
	anchor_offset = Vector2.ZERO
	anchor = source
	_label.text = dialogue.text
	_hold_seconds = dialogue.get("hold_seconds", _settings.dialogue_hold_seconds)
	var rows := ceili(dialogue.text.length() * float(_settings.dialogue_font_size) / 318.0)
	_panel.size.y = maxf(82, rows * _settings.dialogue_font_size * 1.5 + 20)
	_label.size = _panel.size - Vector2(32, 20)
	_elapsed = 0
	active = true
	show()
	_panel.modulate.a = 0

func dismiss() -> void:
	if active:
		active = false
		hide()
		finished.emit()

func _process(delta: float) -> void:
	if not active or not _focused:
		return
	_elapsed += delta
	_panel.modulate.a = smoothstep(0, _settings.dialogue_fade_seconds, _elapsed)
	if is_instance_valid(anchor):
		var point := anchor.get_global_transform_with_canvas().origin + anchor_offset
		var viewport := get_viewport_rect().size
		_panel.position = Vector2(clampf(point.x - 175, 20, viewport.x - 370), clampf(point.y - _panel.size.y - 123, 90, viewport.y - _panel.size.y - 120))
	if _elapsed >= _settings.dialogue_fade_seconds + _hold_seconds:
		dismiss()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true

func _input(event: InputEvent) -> void:
	if not active or _elapsed < _settings.dialogue_fade_seconds:
		return
	if event is InputEventScreenTouch and event.pressed and _panel.get_global_rect().has_point(event.position):
		dismiss()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _panel.get_global_rect().has_point(event.position):
		dismiss()
