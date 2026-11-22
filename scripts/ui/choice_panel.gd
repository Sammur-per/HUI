class_name ChoicePanel
extends Control

signal selected(choice_id: String)
var active := false
var buttons: Array[TouchAction] = []
var _settings: Dictionary
var _anchor := Vector2.ZERO

func configure(settings: Dictionary, options: Array) -> void:
	_settings = settings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for option in options:
		var button := TouchAction.new()
		button.caption = option.text
		button.activated.connect(_select.bind(String(option.id)))
		add_child(button)
		buttons.append(button)
	close_silent()

func place(anchor: Vector2) -> void:
	_anchor = anchor + Vector2(_settings.offset_x, _settings.offset_y)
	for index in buttons.size():
		var button := buttons[index]
		button.size = Vector2(_settings.button_width, _settings.button_height)
		button.position = _anchor - button.size / 2 - Vector2(0, (buttons.size() - 1 - index) * (_settings.button_height + _settings.button_gap))

func open() -> void:
	active = true
	for button in buttons:
		button.clear_touch()
	show()

func close_silent() -> void:
	active = false
	for button in buttons:
		button.clear_touch()
	hide()

func _select(id: String) -> void:
	if not active:
		return
	close_silent()
	selected.emit(id)
