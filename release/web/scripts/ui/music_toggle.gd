extends Button
var _notice: Label
var _fade: Tween
func _ready() -> void:
	name="BackgroundMusicToggle"
	focus_mode=Control.FOCUS_ALL
	custom_minimum_size=Vector2(52,52)
	size=Vector2(52,52)
	for state in ["normal","hover","pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	pressed.connect(_toggle)
	MusicService.enabled_changed.connect(_sync)
	get_viewport().size_changed.connect(_layout)
	_notice=Label.new()
	_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_notice.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	_notice.add_theme_font_size_override("font_size",18)
	_notice.add_theme_color_override("font_color",Color("#64533F"))
	_notice.position=Vector2(-190,12)
	_notice.size=Vector2(180,32)
	_notice.modulate.a=0
	add_child(_notice)
	_layout()
	_sync(MusicService.enabled)
func _layout() -> void:
	var screen:=DisplayServer.screen_get_size()
	var safe:=DisplayServer.get_display_safe_area()
	var factor:=get_viewport_rect().size.x/maxf(screen.x,1)
	var right:=maxf(0,screen.x-safe.end.x)*factor if safe.size.x>0 else 0.0
	var bottom:=maxf(0,screen.y-safe.end.y)*factor if safe.size.y>0 else 0.0
	position=get_viewport_rect().size-size-Vector2(22+right,22+bottom)
func _process(_delta: float) -> void:
	# The navigation theme belongs to menu pages, not the in-game HUD.
	visible=not MusicService.current_theme.is_empty()
func _sync(value: bool) -> void:
	tooltip_text="背景音乐：%s（点击%s）"%["开" if value else "关","关闭" if value else "开启"]
	queue_redraw()
func _toggle() -> void:
	MusicService.set_enabled(not MusicService.enabled)
	_notice.text="音乐已开启" if MusicService.enabled else "音乐已关闭"
	_notice.modulate.a=1
	if _fade!=null and _fade.is_valid(): _fade.kill()
	_fade=create_tween()
	_fade.tween_interval(1.0)
	_fade.tween_property(_notice,"modulate:a",0.0,0.4)
func _draw() -> void:
	var ink:=Color("#64533F")
	draw_circle(size/2,25,Color("#F1E6CE"))
	draw_arc(size/2,24,0,TAU,80,Color(ink,0.65 if is_hovered() or has_focus() else 0.3),1,true)
	draw_line(Vector2(21,33),Vector2(21,17),ink,1.8,true)
	draw_polyline(PackedVector2Array([Vector2(21,18),Vector2(33,14),Vector2(33,29)]),ink,1.8,true)
	_note_head(Vector2(17,34))
	_note_head(Vector2(29,30))
	if not MusicService.enabled:
		draw_line(Vector2(13,13),Vector2(39,39),Color("#F1E6CE"),5,true)
		draw_line(Vector2(13,13),Vector2(39,39),ink,1.8,true)
func _note_head(at: Vector2) -> void:
	draw_set_transform(at,-0.25,Vector2(1,0.65))
	draw_circle(Vector2.ZERO,4,Color("#64533F"))
	draw_set_transform(Vector2.ZERO)
