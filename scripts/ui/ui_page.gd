extends Control
class_name UIPage

## Base for every navigation page. Pages are built once, preloaded at startup and
## then only shown/hidden — switching never instantiates, so there is nothing to
## stutter on. Scroll position survives page switches and backgrounding.

var page_id := "page"
var title := ""

var scroll: ScrollContainer
var content: VBoxContainer
var _saved_scroll := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	scroll = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	# 内容列居中并限制最大宽度：横屏大屏（1600+ 逻辑像素）上不会把内容挤在左边
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(row)
	var lead := Control.new()
	lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lead)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_theme_constant_override("separation", UITheme.space("gap", 16))
	var padding := MarginContainer.new()
	padding.add_theme_constant_override("margin_top", UITheme.space("page", 28))
	padding.add_theme_constant_override("margin_bottom", UITheme.space("page", 28))
	padding.add_child(content)
	row.add_child(padding)
	var tail := Control.new()
	tail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tail)
	get_viewport().size_changed.connect(_fit_content)
	_fit_content()
	build()

## Override in each page: add content into `content`.
func build() -> void:
	pass

func _fit_content() -> void:
	if not is_instance_valid(content):
		return
	var available: float = get_viewport_rect().size.x - UITheme.space("rail", 96) - UITheme.space("page", 28) * 2.0
	content.custom_minimum_size = Vector2(minf(1180.0, maxf(560.0, available)), 0)

func activate(active: bool) -> void:
	# remember before hiding: collapsing the page resets the scroll container
	if not active:
		_remember_scroll()
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	set_process(active)
	set_process_input(active)
	set_process_unhandled_input(active)
	mouse_filter = Control.MOUSE_FILTER_PASS if active else Control.MOUSE_FILTER_IGNORE
	if active:
		_restore_scroll()

func _remember_scroll() -> void:
	if is_instance_valid(scroll):
		_saved_scroll = scroll.scroll_vertical

func _restore_scroll() -> void:
	if not is_instance_valid(scroll):
		return
	await get_tree().process_frame
	scroll.scroll_vertical = _saved_scroll

func clear_content() -> void:
	for child in content.get_children():
		child.queue_free()

## Lists fade in with a 30ms stagger, capped at 6 items, per the motion spec.
func stagger(nodes: Array) -> void:
	var limit := int(UITheme.motion("stagger_max", 6))
	var step := UITheme.seconds("stagger_ms", 0.03)
	for index in mini(nodes.size(), limit):
		var node: Control = nodes[index]
		if not is_instance_valid(node):
			continue
		node.modulate = Color(1, 1, 1, 0.0)
		var tw := UITheme.ease_in_out(node.create_tween())
		tw.tween_interval(step * float(index))
		tw.tween_property(node, "modulate:a", 1.0, 0.18)
