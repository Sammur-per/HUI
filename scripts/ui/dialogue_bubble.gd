class_name DialogueBubble
extends Control

signal finished
var active := false
var anchor: Node2D
var _label: Label
var _panel: Panel
var _elapsed := 0.0
var _settings: Dictionary

func configure(settings: Dictionary) -> void:
	_settings = settings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", ChapterStyle.paper())
	_panel.size = Vector2(350, 82)
	add_child(_panel)
	_label = ChapterStyle.label(int(settings.dialogue_font_size))
	_label.size = _panel.size
	_panel.add_child(_label)
	hide()

func speak(dialogue: Dictionary, source: Node2D) -> void:
	anchor = source
	_label.text = dialogue.text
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
	if not active:
		return
	_elapsed += delta
	_panel.modulate.a = smoothstep(0, _settings.dialogue_fade_seconds, _elapsed)
	if is_instance_valid(anchor):
		var point := anchor.get_global_transform_with_canvas().origin
		var viewport := get_viewport_rect().size
		_panel.position = Vector2(clampf(point.x - 175, 20, viewport.x - 370), clampf(point.y - 205, 90, viewport.y - 260))
	if _elapsed >= _settings.dialogue_fade_seconds + _settings.dialogue_hold_seconds:
		dismiss()

func _input(event: InputEvent) -> void:
	if not active or _elapsed < _settings.dialogue_fade_seconds:
		return
	if event is InputEventScreenTouch and event.pressed and _panel.get_global_rect().has_point(event.position):
		dismiss()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _panel.get_global_rect().has_point(event.position):
		dismiss()
