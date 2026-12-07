extends Control
var art: Control
var star: Control
var enter: Button
var entering := false
var hit_count := 0
@export var prologue_state_path := "user://prologue.cfg"
@export var force_prologue := false
var prologue: Control
var _prologue_complete := false
signal selected
var expanded:=false
const SOURCE := Vector2(1672,941)
const PAPER := Color("#F1E6CE")
func _ready() -> void:
	MusicService.play_theme("entrance")
	get_tree().root.set_meta("hui_current_flow",true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := ColorRect.new()
	paper.color=PAPER
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	art=preload("res://scripts/ui/entrance_disc.gd").new()
	star=art
	art.name="DynamicWorldEntrance"
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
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
			star.release_prologue()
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
	var ratio := minf(vp.x/SOURCE.x,vp.y/SOURCE.y)*0.96
	art.size=SOURCE*ratio
	star.fit(ratio)
	art.position=(vp-art.size)*0.5
	var centre := art.position+Vector2(star.layout.center[0],star.layout.center[1])*ratio
	enter.size=Vector2.ONE*140*ratio
	enter.position=centre-enter.size*0.5
func _enter() -> void:
	if entering or (is_instance_valid(prologue) and not _prologue_complete):
		return
	entering=true
	hit_count+=1
	star.start_enter()
	enter.disabled=true
	expanded=true
	MusicService.play_theme("navigation")
	selected.emit()
