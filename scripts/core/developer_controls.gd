extends Node

var _button: Button
var _held := 0.0
var _restarted := false
var _hold_seconds := 1.2
var _holding := false

func _ready() -> void:
	if not OS.is_debug_build():
		set_process_input(false)
		return
	_button = Button.new()
	_button.size = Vector2(164, 44)
	_hold_seconds = WorldData.read_json("res://data/tuning.json").act1.debug_restart_hold
	_button.tooltip_text = "长按重开新游戏"
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_color_override("font_color", Color("#314c4a"))
	_button.add_theme_color_override("font_hover_color", Color("#314c4a"))
	_button.add_theme_color_override("font_pressed_color", Color("#314c4a"))
	_button.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#d5c599") if state == "pressed" else Color("#f1e6ce")
		style.border_color = Color("#a4ad91")
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		_button.add_theme_stylebox_override(state, style)
	add_child(_button)
	_button.button_down.connect(_pressed)
	_button.button_up.connect(_released)
	WorldState.act_changed.connect(_update_text)
	WorldState.state_replaced.connect(_refresh)
	get_viewport().size_changed.connect(_layout)
	_refresh()
	_layout()

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var top := 16.0
	if OS.has_feature("android"):
		var screen := DisplayServer.screen_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if screen.y > 0:
			top += maxf(0, safe.position.y) * viewport_size.y / screen.y
	_button.position = Vector2((viewport_size.x - _button.size.x) / 2, top)

func _refresh() -> void:
	_update_text(WorldState.get_act())

func _update_text(act: int) -> void:
	_button.text = "调试 %d/5 · %s" % [act, WorldState.get_time_of_day()]

func _next_act() -> void:
	WorldState.change_act(WorldState.get_act() % 5 + 1)

func _released() -> void:
	_holding = false
	if not _restarted:
		_next_act()

func _pressed() -> void:
	_held = 0
	_restarted = false
	_holding = true

func _process(delta: float) -> void:
	if _holding and not _restarted:
		_held += delta
		if _held >= _hold_seconds:
			_restarted = true
			SaveService.new_game()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_holding = false
		_restarted = true

func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode >= KEY_F1 and event.physical_keycode <= KEY_F5:
			WorldState.change_act(event.physical_keycode - KEY_F1 + 1)
