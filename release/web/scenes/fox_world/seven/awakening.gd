extends Control
## Presentation reads the resident scene; only the completed handoff can enable exploration.
enum Phase { NOT_STARTED, DARKNESS, SCENT, HEARING, WORLD_REVEAL, FOX_COLORIZATION, CLEARING_REVEAL, COMPLETED, SKIPPED }
const ENDS := [3.0, 7.0, 11.0, 15.4, 17.8, 22.0]
const SCORE := preload("res://assets/fox_world/awaken51/awakening.wav")
const CUES := [preload("res://assets/fox_world/awaken51/cue_0.webp"), preload("res://assets/fox_world/awaken51/cue_1.webp"), preload("res://assets/fox_world/awaken51/cue_2.webp"), preload("res://assets/fox_world/awaken51/cue_3.webp"), preload("res://assets/fox_world/awaken51/cue_4.webp"), preload("res://assets/fox_world/awaken51/cue_5.webp"), preload("res://assets/fox_world/awaken51/cue_6.webp"), preload("res://assets/fox_world/awaken51/cue_7.webp")]
var phase := Phase.NOT_STARTED
var time := 0.0
var forest
var waiting:=false
var seen_time:=0.0
var focal:=ColorRect.new()
var original_offset: Vector2
var original_zoom: Vector2
var touches := {}
var next_tap := 0.0
var skip := Label.new()
var caption := Label.new()
var voices: Array[AudioStreamPlayer] = []
var held := false
var ending := false
var camera_scale := 1.0
var camera_shift := Vector2.ZERO

func mount(world)->void:
	forest=world
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	original_offset=forest.camera.offset
	original_zoom=forest.camera.zoom
	add_child(focal)
	focal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var lens:=ShaderMaterial.new()
	lens.shader=preload("res://scenes/fox_world/seven/den_focus.gdshader")
	focal.material=lens
	add_child(skip)
	skip.text="跳过"
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left=-92
	skip.offset_top=22
	skip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.anchor_top=.65
	caption.anchor_bottom=.79
	caption.offset_top=0
	caption.offset_bottom=0
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",36)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for label in [skip,caption]:
		label.add_theme_color_override("font_color",Color("#e4d8ba"))
		label.add_theme_color_override("font_outline_color",Color("#554a3c"))
		label.add_theme_constant_override("outline_size",3)
	var voice:=AudioStreamPlayer.new()
	if OS.has_feature("web"):voice.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	voice.stream=SCORE
	add_child(voice)
	voices.append(voice)
	enter(Phase.DARKNESS)
	project(1.0)

func enter(value:int)->void:
	phase=value
	caption.text=""
	match phase:
		Phase.DARKNESS:
			forest.player.change("rest")
			voices[0].volume_db=0
			voices[0].play()
		Phase.SCENT:
			forest.player.change("sniff")
			caption.text="一股带着湿润泥土与草木的气息，缓缓传来。"
		Phase.HEARING:
			caption.text="远处，几声鸟鸣穿过林间，风也随之而来。"
			forest.player.change("listen")
		Phase.WORLD_REVEAL:
			caption.text="万物，已有其息。"
		Phase.FOX_COLORIZATION:
			forest.player.change("listen")
			caption.text="生命，自有其形。"
		Phase.CLEARING_REVEAL:
			forest.player.change("idle")
			caption.text="此刻，借万物之身，感天地之息。"

func _process(delta:float)->void:
	if not is_instance_valid(forest) or held or ending:return
	seen_time+=delta
	if waiting:return
	time=minf(time+delta,22.)
	while phase<Phase.CLEARING_REVEAL and time>=ENDS[phase-1]:enter(phase+1)
	project(delta)
	if time>=22.:
		waiting=true
		caption.text="林间初醒　·　轻触，开始探索"
		caption.modulate.a=1.

func project(delta:float)->void:
	var sweep:=smoothstep(18.,20.,time)*(1.-smoothstep(20.,22.,time))
	var zoom:=lerpf(2.,2.35,smoothstep(10.,14.,time))
	zoom=lerpf(zoom,1.,smoothstep(17.9,21.9,time))-.12*sweep
	var shift:Vector2=(Vector2(0,-32)-original_offset)*(1.-smoothstep(18.,22.,time))+Vector2(120,-35)*sweep
	var blend:=1.-exp(-delta*14.)
	camera_shift=camera_shift.lerp(shift,blend)
	camera_scale=lerpf(camera_scale,zoom,blend)
	forest.camera.zoom=original_zoom*camera_scale
	forest.camera.offset=original_offset+camera_shift
	var fox=forest.player
	fox.sprite.self_modulate.a=smoothstep(11.7,14.3,time)
	fox.echo_sprite.hide()
	fox.pigment.set_shader_parameter("opacity",1.)
	fox.pigment.set_shader_parameter("breath",.004*sin(time*2.2))
	fox.pigment.set_shader_parameter("ear_turn",.009*sin(time*2.1))
	fox.pigment.set_shader_parameter("tail_sway",.005*sin(time))
	fox.color_strength=lerpf(.12,1.,smoothstep(15.4,17.8,time))
	fox.update_layers()
	focal.material.set_shader_parameter("softness",1.-smoothstep(11.,14.9,time))
	var start:float=0. if phase==1 else ENDS[phase-2]
	var end:float=ENDS[phase-1]
	caption.modulate.a=smoothstep(start,start+.6,time)*(1.-smoothstep(end-.7,end,time))
	skip.modulate.a=smoothstep(10.,10.6,time)
	queue_redraw()

func _draw()->void:
	if not is_instance_valid(forest):return
	var dark:=1.-smoothstep(11.,13.5,time)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.065,.056,.048,dark))
	if phase not in [Phase.SCENT,Phase.HEARING]:return
	var frame:=clampi(int((time-3.)*30.),0,239)
	var cell:=frame%30
	var region:=Rect2((cell%5)*640,(cell/5)*180,640,180)
	draw_texture_rect_region(CUES[frame/30],Rect2(0,size.y*140./720.,size.x,size.y*.5),region)

func _input(event:InputEvent)->void:
	if not is_instance_valid(forest) or ending:return
	get_viewport().set_input_as_handled()
	if held:
		if get_window().has_focus() and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)):
			suspend(false)
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:touches.erase(event.index);return
		var first:=touches.is_empty()
		touches[event.index]=true
		if first:tap(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=InputEvent.DEVICE_ID_EMULATION:
		tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:finish(true)
		elif event.keycode in [KEY_SPACE,KEY_ENTER]:tap(Vector2.ZERO)

func tap(point:Vector2)->void:
	if skip.modulate.a>.5 and skip.get_global_rect().grow(10.).has_point(point):finish(true);return
	if seen_time<next_tap:return
	if waiting:finish(false);return
	if phase>=Phase.CLEARING_REVEAL:return
	time=ENDS[phase-1]
	voices[0].play(time)
	next_tap=seen_time+.55
	enter(phase+1)

func suspend(value:bool)->void:
	held=value
	touches.clear()
	for voice in voices:voice.stream_paused=value

func finish(skipped:bool)->void:
	if ending:return
	ending=true
	phase=Phase.SKIPPED if skipped else Phase.COMPLETED
	forest.camera.offset=original_offset
	forest.camera.zoom=original_zoom
	forest.player.sprite.self_modulate.a=1.
	for voice in voices:voice.stop();voice.stream=null
	forest._complete_awakening()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not OS.has_feature("android") and is_instance_valid(forest) and forest.waking:
		get_tree().quit()
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED] and held:suspend(false)

func _exit_tree()->void:
	if not is_instance_valid(forest):return
	for item in forest.hidden_layers:
		if is_instance_valid(item):item.show()
	for voice in voices:
		if is_instance_valid(voice):voice.stop();voice.stream=null
