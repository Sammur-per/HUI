class_name TextSequence
extends Control

signal advanced(index: int)
signal finished
var active := false
var index := 0
var _lines: Array
var _tuning: Dictionary
var _text: Label
var _hint: Label
var _skip: TouchAction
var _elapsed := 0.0
var _menu_exclusion := Rect2()

func configure(tuning: Dictionary, labels: Dictionary) -> void:
	_tuning = tuning
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := ColorRect.new()
	paper.color = Color("#f1e6ce")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	_text = ChapterStyle.label(int(tuning.intro_font_size))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_hint = ChapterStyle.label(16, Color("#858c76"))
	_hint.text = labels["continue"]
	add_child(_hint)
	_skip = TouchAction.new()
	_skip.caption = labels.skip
	_skip.size = Vector2(112, 52)
	_skip.activated.connect(_finish)
	add_child(_skip)
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide()

func set_menu_exclusion(rect: Rect2) -> void:
	_menu_exclusion = rect
	_layout()

func _layout() -> void:
	var viewport := get_viewport_rect().size
	_text.position = Vector2((viewport.x - 720) / 2, viewport.y / 2 - 90)
	_text.size = Vector2(720, 180)
	_hint.position = Vector2(viewport.x / 2 - 120, viewport.y - 90)
	_hint.size = Vector2(240, 40)
	_skip.position = Vector2(viewport.x - 180, 36)
	if _menu_exclusion.has_area():
		_skip.position.x = minf(_skip.position.x, _menu_exclusion.position.x - _skip.size.x - 16)

func play(lines: Array, from_index := 0) -> void:
	_lines = lines
	index = from_index
	active = true
	show()
	_show_line()

func _show_line() -> void:
	if index >= _lines.size():
		_finish()
		return
	_text.text = _lines[index].text
	_text.add_theme_color_override("font_color", Color("#8f654c") if _lines[index].is_wish else Color("#314c4a"))
	_text.modulate.a = 0
	_elapsed = 0

func advance() -> void:
	if not active or _elapsed < _tuning.advance_guard_seconds:
		return
	index += 1
	advanced.emit(index)
	_show_line()

func _finish() -> void:
	if not active:
		return
	active = false
	_skip.clear_touch()
	hide()
	finished.emit()

func _process(delta: float) -> void:
	if active:
		_elapsed += delta
		_text.modulate.a = smoothstep(0, _tuning.intro_fade_seconds, _elapsed)

func _input(event: InputEvent) -> void:
	if not active:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and _menu_exclusion.has_point(event.position):
		return
	var next: bool = event is InputEventScreenTouch and event.pressed and not event.canceled and not _skip.get_global_rect().has_point(event.position)
	next = next or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android") and not _skip.get_global_rect().has_point(event.position))
	next = next or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER])
	if next:
		advance()
		get_viewport().set_input_as_handled()
