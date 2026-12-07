extends "res://scripts/ui/m4b_actor.gd"
const SCOPE := preload("res://scripts/ui/fox_world/r2a/motion_scope.gd")
const FADE := .14
var motion := "idle"
var sensing := ""
var access: FoxWorldAssetAccess
var cached_layers: Dictionary={}
var rng:=RandomNumberGenerator.new()
var quiet_timer:=4.
var natural:="idle"
var action:=""
var action_left:=0.
var fade_left:=0.
var echo_sprite:=Sprite2D.new()
var base_scale:=1.
var running_requested:=false
var phase:=0.
var tail_phase:=0.
var rest_next:=false
var glance_in:=2.0
var glance_left:=0.0
var glance_sign:=1.0
var was_moving:=false

func enable_motion(world:B2PlayableForest) -> bool:
	var scope:=SCOPE.new()
	scope.documents=world.manager.contracts.documents.duplicate(true)
	for use:Dictionary in scope.documents.asset_usage.bindings:
		if use.entity_instance_id==SCOPE.FOX:
			use.allowed_actions=SCOPE.CLIPS.duplicate()
			use.review_basis.evidence.append("docs/fox_world_m5/r2a/report.md")
	access=FoxWorldAssetAccess.new(world.manager._pack,scope)
	for clip:String in SCOPE.CLIPS:
		var permit:=access.resolve_entity(SCOPE.FOX,clip)
		if not permit.ok or permit.action!=clip:return false
		var frames:Array=[]
		for i in sprite.sprite_frames.get_frame_count(clip):
			var result:=access.animation_frame(SCOPE.FOX,clip,i)
			if not result.ok:return false
			frames.append(result.layers)
		cached_layers[clip]=frames
	base_scale=absf(sprite.scale.y)
	pigment.shader=preload("res://scripts/ui/fox_world/r2a/anatomy.gdshader")
	echo_sprite.centered=false
	echo_sprite.offset=sprite.offset
	echo_sprite.visible=false
	add_child(echo_sprite)
	rng.seed=int(world.exploration.snapshot().world_seed)
	quiet_timer=rng.randf_range(3.5,7.)
	update_layers()
	return true

func update_layers() -> void:
	if cached_layers.is_empty():
		super.update_layers()
		return
	var row:Dictionary=cached_layers[sprite.animation][sprite.frame]
	pigment.set_shader_parameter("line_texture",row.line)
	pigment.set_shader_parameter("mask_texture",row.mask)
	pigment.set_shader_parameter("color_strength",color_strength)

func respond(verb:String) -> void:
	action=verb
	action_left=1.15 if verb=="observe" else 1.45

func change(next:String) -> void:
	if motion==next:return
	var clip:=next
	if next=="observe":clip="idle"
	if next=="interact":clip="sniff"
	if sprite.animation!=StringName(clip):
		echo_sprite.texture=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
		echo_sprite.transform=sprite.transform
		echo_sprite.material=pigment.duplicate()
		echo_sprite.visible=true
		fade_left=FADE
		sprite.play(clip)
	motion=next

func _physics_process(delta:float) -> void:
	if cached_layers.is_empty():return
	var axis:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var moving:=axis.length_squared()>.001
	var fast:=running_requested or Input.is_physical_key_pressed(KEY_SHIFT)
	velocity=axis*(195. if fast else 120.)
	if absf(axis.x)>.01:direction=signf(axis.x)
	move_and_slide()
	var next:=natural
	var travelling:=moving and get_real_velocity().length()>1.
	if travelling:
		change("run" if fast else "walk")
		natural="idle"
		if not was_moving:quiet_timer=rng.randf_range(4.,8.)
		action_left=0.
	else:
		if action_left>0.:
			next=action
			action_left-=delta
		elif sensing!="":
			next=sensing
		else:
			quiet_timer-=delta
			if quiet_timer<=0.:
				if natural=="idle":
					natural="rest" if rest_next or rng.randf()<.4 else "observe"
					rest_next=natural!="rest"
					quiet_timer=rng.randf_range(2.2,5.)
				else:
					natural="idle"
					quiet_timer=rng.randf_range(4.,9.)
			next=natural
		change(next)
	was_moving=travelling
	sprite.scale=Vector2(base_scale*direction,base_scale)
	phase+=delta
	tail_phase+=delta*(1.12+.24*sin(phase*.27))
	var upright:=motion in ["idle","observe","listen"]
	pigment.set_shader_parameter("ear_anchor",Vector2(.59,.29) if upright else Vector2(.74,.50))
	glance_in-=delta
	if glance_in<=0.:
		glance_left=.43
		glance_sign=-1. if rng.randf()<.5 else 1.
		glance_in=rng.randf_range(1.3,3.2) if motion=="listen" or sensing=="listen" else rng.randf_range(3.,7.)
	glance_left=maxf(0.,glance_left-delta)
	var flick:=sin(PI*glance_left/.43)*glance_sign
	pigment.set_shader_parameter("ear_turn",flick*(.014 if motion in ["observe","listen"] or sensing=="listen" else .008))
	pigment.set_shader_parameter("tail_sway",sin(tail_phase)*(.006 if upright else .0025))
	pigment.set_shader_parameter("breath",sin(phase*2.2)*.0035+(.005 if sensing=="sniff" and moving else 0.))
	if echo_sprite.visible:
		fade_left=maxf(0.,fade_left-delta)
		echo_sprite.material.set_shader_parameter("opacity",fade_left/FADE)
		pigment.set_shader_parameter("opacity",1.-fade_left/FADE)
		echo_sprite.visible=fade_left>0.
