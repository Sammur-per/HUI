extends Control
var art: TextureRect
var enter: Button
var entering := false
var hit_count := 0
@export var prologue_state_path := "user://prologue.cfg"
@export var force_prologue := false
var prologue: Control
var _prologue_complete := false
const SHELL := "res://scenes/app.tscn"
const SOURCE := Vector2(1672,941)
const PAPER := Color("#F1E6CE")
func _ready() -> void:
	get_tree().root.set_meta("hui_current_flow",true)
	UIRouter.world_back=Callable()
	UIRouter.quit_requested.connect(_confirm_exit)
	var paper := ColorRect.new()
	paper.color=PAPER
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	art=TextureRect.new()
	art.texture=preload("res://assets/ui/brand/world-entrance-66.jpg")
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader=preload("res://assets/ui/brand/entrance-selective.gdshader")
	art.material=material
	add_child(art)
	enter=Button.new()
	enter.name="EnterMedallion"
	enter.tooltip_text="入洄"
	enter.focus_mode=Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus","disabled"]:
		enter.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	enter.pressed.connect(_enter)
	enter.gui_input.connect(_guard_corner)
	add_child(enter)
	get_viewport().size_changed.connect(_layout)
	_layout()
	var prologue_script := preload("res://scripts/ui/life_prologue.gd")
	if force_prologue or not prologue_script.has_viewed(prologue_state_path):
		enter.disabled=true
		art.modulate.a=0
		prologue=prologue_script.new()
		prologue.state_path=prologue_state_path
		prologue.setup(self)
		prologue.completed.connect(func(_skipped: bool) -> void:
			_prologue_complete=true
			prologue=null)
		add_child(prologue)
	else:
		_prologue_complete=true
	print("HUI_CURRENT_ENTRANCE accents=6 icon=water-ripple navigation=current")
func _guard_corner(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.position.distance_to(enter.size*0.5)>enter.size.x*0.5:
			enter.accept_event()
func _layout() -> void:
	var vp := get_viewport_rect().size
	var ratio := minf(vp.x/(SOURCE.x*0.94),vp.y/SOURCE.y)*0.96
	art.size=SOURCE*Vector2(0.94,1)*ratio
	art.position=(vp-art.size)*0.5
	var centre := art.position+Vector2(835*0.94,474)*ratio
	enter.size=Vector2.ONE*140*ratio
	enter.position=centre-enter.size*0.5
func _enter() -> void:
	if entering or (is_instance_valid(prologue) and not _prologue_complete):
		return
	entering=true
	hit_count+=1
	enter.disabled=true
	var err := ResourceLoader.load_threaded_request(SHELL)
	if err!=OK:
		entering=false
		enter.disabled=false
		return
	var tween := create_tween()
	tween.tween_property(art,"modulate:a",0.0,0.65)
	await tween.finished
	var deadline := Time.get_ticks_msec()+8000
	while ResourceLoader.load_threaded_get_status(SHELL)==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(SHELL)!=ResourceLoader.THREAD_LOAD_LOADED:
		art.modulate.a=1
		entering=false
		enter.disabled=false
		return
	get_tree().root.set_meta("hui_from_entrance",true)
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(SHELL))
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_enter()

func _confirm_exit() -> void:
	if is_instance_valid(prologue):
		prologue.finish(true)
		return
	if has_node("ExitSheet"):
		return
	var sheet := preload("res://scripts/ui/ui_sheet.gd").new()
	sheet.name="ExitSheet"
	sheet.theme=UITheme.theme()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",12)
	body.add_child(UIKit.label("离开洄？",UITheme.size("world_title",30),true))
	body.add_child(UIKit.wrap_label("已保存的旅程会保留。",UITheme.size("body",19)))
	body.add_child(UIKit.button("取消",UIKit.Variant.SECONDARY,func() -> void: sheet.close()))
	body.add_child(UIKit.button("退出",UIKit.Variant.PRIMARY,func() -> void: get_tree().quit()))
	sheet.closed.connect(func(_route: String) -> void: sheet.queue_free())
	sheet.open("quit",func() -> Control: return body,preload("res://scripts/ui/ui_sheet.gd").Kind.CENTER)
