class_name R2GroundSample
extends RArtSample
var soil: R2ForestGround
var ground_stage:=3
var full_review:=true
var timing: Dictionary={"parent_process_max_usec":0,"r2_process_max_usec":0,"state_sync_calls":0,"trace_events":0}

func _ready() -> void:
	ground_marks.free()
	soil=R2ForestGround.new()
	ground_marks=soil
	if not soil.load_cache():
		push_error("R2 cache verification failed")
		return
	super._ready()
	set_ground_stage(3,true)

func _build_ground() -> void:
	super._build_ground()
	for node in get_children():
		if node is ColorRect and node.z_index==-30:
			soil.bind_base(node)

func set_ground_stage(stage: int,review: bool=false) -> void:
	ground_stage=clampi(stage,0,3);full_review=review
	var focus:=Vector2(1190,880)
	super.set_palette(0 if ground_stage==0 else .65)
	soil.set_stage(ground_stage,full_review,focus)
	for key: String in sprites:
		var point: Vector2=roots[key].position
		var amount:=0.0
		if full_review:
			amount=[0.0,.16,.38,.65][ground_stage]
		else:
			amount=soil.trace_weight(point)*.18 if ground_stage>=1 else 0.0
			if ground_stage>=2:amount=maxf(amount,(1-smoothstep(.55,1.0,((point-focus)/Vector2(410,240)).length()))*.38)
			if ground_stage>=3:amount=maxf(amount,(1-smoothstep(.55,1.0,((point-focus)/Vector2(260,155)).length()))*.65)
		sprites[key].material.set_shader_parameter("color_strength",amount)

func _process(delta: float) -> void:
	var start:=Time.get_ticks_usec()
	var syncing: bool=initialized and _sync_elapsed+delta>.25
	super._process(delta)
	var parent_usec:=Time.get_ticks_usec()-start
	timing.parent_process_max_usec=maxi(timing.parent_process_max_usec,parent_usec)
	if syncing:timing.state_sync_calls+=1
	if initialized and soil.is_visible_in_tree():
		var revision: int=soil.trace_revision
		soil.track_position(player.position,player.velocity.length()>1 and player.sprite.animation==&"walk")
		if revision!=soil.trace_revision:
			timing.trace_events+=soil.trace_revision-revision
			if not full_review:set_ground_stage(ground_stage,false)
	timing.r2_process_max_usec=maxi(timing.r2_process_max_usec,Time.get_ticks_usec()-start)

func _build_hud() -> void:
	add_child(hud)
	var title:=Label.new();title.position=Vector2(22,14)
	title.text="洄 HUI · R2地表生态样板 / 保留原450px构图 / 待人工审核"
	title.add_theme_color_override("font_color",Color("314c4a"));title.add_theme_font_size_override("font_size",20);hud.add_child(title)
	var hint:=Label.new();hint.position=Vector2(22,44)
	hint.text="WASD移动 · 0线描 / 1行迹 / 2感知 / 3知识显色预览 · P轮换 · F1原碰撞 · 不存档"
	hint.add_theme_color_override("font_color",Color("536451"));hint.add_theme_font_size_override("font_size",14);hud.add_child(hint)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_0,KEY_1,KEY_2,KEY_3]:
			set_ground_stage(int(event.keycode-KEY_0),false);return
		if event.keycode==KEY_P:
			set_ground_stage((ground_stage+1)%4,false);return
	super._unhandled_input(event)
