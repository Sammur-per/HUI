extends Control

## One sheet host for every modal surface: bottom sheets (pause, settings, confirm)
## and right drawers (world detail). Rises/slides only by position + modulate;
## fully state-driven so Android back and outside taps both close it.

signal closed(route: String)

enum Kind { BOTTOM, DRAWER, CENTER }

var _dim: ColorRect
var _panel: PanelContainer
var _body: VBoxContainer
var _handle: Control
var _close_button: Button
var _kind := Kind.BOTTOM
var _route := ""
var _tween: Tween
var _drag_start := 0.0
var _dragging := false
var _ratio := 0.62
var _closing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(UITheme.color("ink"), 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.color("paper_light"), "lg"))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	_panel.add_child(_body)

	_handle = ColorRect.new()
	_handle.color = Color(UITheme.color("ink"), 0.18)
	_handle.custom_minimum_size = Vector2(44, 4)
	_handle.mouse_filter = Control.MOUSE_FILTER_STOP
	_handle.gui_input.connect(_on_panel_input)
	_body.add_child(_handle)

	_close_button = UIKit.button("关闭", UIKit.Variant.TEXT, close)
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_body.add_child(_close_button)

func route() -> String:
	return _route

func is_open() -> bool:
	return visible and _route != ""

func open(route: String, build: Callable, kind := Kind.BOTTOM, ratio := 0.62) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_route = route
	_closing = false
	_ratio = ratio
	_kind = kind
	for child in _body.get_children():
		if child != _handle and child != _close_button:
			_body.remove_child(child)
			child.queue_free()
	_handle.visible = kind == Kind.BOTTOM
	if build.is_valid():
		var content: Control = build.call()
		if is_instance_valid(content):
			_body.add_child(content)
	_body.move_child(_handle, 0)
	_body.move_child(_close_button, _body.get_child_count() - 1)
	visible = true
	_panel.modulate.a = 0.0
	_close_button.visible = kind != Kind.CENTER
	# Container minimum sizes settle after insertion/removal. Never size a new
	# dialog using the previous body's cached height (especially at mobile scale).
	await get_tree().process_frame
	if _route != route or _closing:
		return
	_layout(ratio)
	await get_tree().process_frame
	if _route != route or _closing:
		return
	_layout(ratio)
	_play_open()

func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	var route := _route
	_route = ""
	var target := _hidden_position()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = UITheme.ease_in_out(create_tween().set_parallel(true))
	_tween.tween_property(_panel, "modulate:a", 0.0, UITheme.seconds("sheet_ms", 0.28))
	_tween.tween_property(_panel, "position", target, UITheme.seconds("sheet_ms", 0.28))
	_tween.tween_property(_dim, "color:a", 0.0, UITheme.seconds("sheet_ms", 0.28) * 0.8)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		_closing = false
		closed.emit(route))

func _layout(ratio := 0.62) -> void:
	if not is_instance_valid(_dim) or not is_instance_valid(_panel):
		return
	var view := get_viewport_rect().size
	_dim.position = Vector2.ZERO
	_dim.size = view
	if _kind == Kind.BOTTOM:
		var height: float = view.y * clampf(ratio, 0.3, 0.9)
		_panel.size = Vector2(view.x, height)
		_panel.position = Vector2(0, view.y - height)
		var box := UITheme.flat_box(UITheme.color("paper_light"), "lg")
		box.corner_radius_bottom_left = 0
		box.corner_radius_bottom_right = 0
		_panel.add_theme_stylebox_override("panel", box)
	elif _kind == Kind.CENTER:
		_panel.size = Vector2(minf(view.x - 64.0, 510.0 * UITheme.scale_factor()), 0)
		_panel.reset_size()
		_panel.size.x = minf(view.x - 64.0, 510.0 * UITheme.scale_factor())
		_panel.position = (view - _panel.size) * 0.5
		var centered_box := UITheme.flat_box(UITheme.color("paper_light"), "lg", 1, UITheme.color("line"))
		centered_box.content_margin_left = 24
		centered_box.content_margin_right = 24
		centered_box.content_margin_top = 24
		centered_box.content_margin_bottom = 24
		_panel.add_theme_stylebox_override("panel", centered_box)
		_panel.size.y = _panel.get_combined_minimum_size().y
		_panel.position = (view - _panel.size) * 0.5
	else:
		var width: float = minf(view.x * 0.46, 620.0)
		_panel.size = Vector2(width, view.y - 48.0)
		_panel.position = Vector2(view.x - width - 24.0, 24.0)
		var box := UITheme.flat_box(UITheme.color("paper_light"), "lg")
		_panel.add_theme_stylebox_override("panel", box)

func _hidden_position() -> Vector2:
	var view := get_viewport_rect().size
	if _kind == Kind.CENTER:
		return _panel.position + Vector2(0, 16)
	if _kind == Kind.BOTTOM:
		return Vector2(0, view.y)
	return Vector2(view.x, _panel.position.y)

func _play_open() -> void:
	var view := get_viewport_rect().size
	var shown := _panel.position
	_panel.position = _hidden_position()
	_panel.modulate.a = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = UITheme.ease_in_out(create_tween().set_parallel(true))
	_tween.tween_property(_panel, "modulate:a", 1.0, UITheme.seconds("sheet_ms", 0.28))
	_tween.tween_property(_panel, "position", shown, UITheme.seconds("sheet_ms", 0.28))
	_tween.tween_property(_dim, "color:a", 0.24, UITheme.seconds("sheet_ms", 0.28) * 0.8)

func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()

func _on_panel_input(event: InputEvent) -> void:
	if _kind != Kind.BOTTOM:
		return
	if event is InputEventScreenDrag:
		_dragging = true
		_panel.position.y = maxf(get_viewport_rect().size.y - _panel.size.y, _panel.position.y + event.relative.y)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_drag_start = event.position.y
		elif _dragging:
			_dragging = false
			var travel: float = event.position.y - _drag_start
			if travel > _panel.size.y * 0.22:
				close()
			else:
				_play_open()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_layout(_ratio)
