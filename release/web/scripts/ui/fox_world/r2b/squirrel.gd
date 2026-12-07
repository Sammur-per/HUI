class_name SquirrelBehaviorSystem
extends CharacterBody2D
const C:=preload("res://scripts/ui/fox_world/r2b/contracts.gd")
const STOPS:=[Vector2(-27,13),Vector2(13,24),Vector2(-55,-14),Vector2(41,-9)]
var state:="idle"
var elapsed:=0.
var pressure_seconds:=0.
var epoch:=0.
var seed_value:=0
var facing:=1.
var visible_fox:=false
var shifted:=false
var picture:=Sprite2D.new()
var ink:=ShaderMaterial.new()
var poses:Dictionary={}
var pose_key:=""
signal transitioned(previous:String,current:String)

func prepare(pack:HuiAssetPack) -> bool:
	var usage:=FoxWorldContracts.new()
	for binding:Dictionary in usage.documents.asset_usage.bindings:
		if binding.entity_instance_id==C.ID:
			binding.allowed_actions.append("jump")
			binding.review_basis.evidence.append("docs/fox_world_m5/r2b/report.md")
	var reader:=FoxWorldAssetAccess.new(pack,usage)
	for clip:String in ["idle","alert","jump","rest"]:
		var result:=reader.resolve_entity(C.ID,clip)
		if not result.ok or result.action!=clip:return false
		for i in result.resource.get_frame_count(clip):
			var layers:=reader.animation_frame(C.ID,clip,i)
			if not layers.ok:return false
			poses[clip+str(i)]=layers.layers
	collision_layer=0 # Actor senses the existing world; adds no blocker to fox routes.
	collision_mask=1
	motion_mode=MOTION_MODE_FLOATING
	var foot:=CollisionShape2D.new()
	var circle:=CircleShape2D.new()
	circle.radius=6.
	foot.shape=circle
	foot.position.y=-4.
	add_child(foot)
	ink.shader=preload("res://scripts/ui/fox_world/r2b/squirrel_ink.gdshader")
	picture.material=ink
	picture.centered=false
	picture.offset=Vector2(-112,-192)
	add_child(picture)
	return true

func restore_resident(rows:Array,clock:float,world_seed:int) -> void:
	position=C.HOME
	seed_value=world_seed
	for row:Dictionary in rows:
		if row.entity_instance_id==C.ID:
			position=Vector2(row.position[0],row.position[1])
			state=row.state
			elapsed=row.elapsed_seconds
	epoch=clock-elapsed
	paint()

func choice(salt:int) -> float:
	# Reconstruct entry choices on cold load without persisting a second random stream.
	return float(hash([seed_value,state,roundi(epoch*10.),salt])%10007)/10007.

func enter(next:String,clock:float) -> void:
	if next==state:return
	var previous:=state
	state=next
	pressure_seconds=0.
	elapsed=0.
	epoch=clock
	transitioned.emit(previous,state)

func decide(dt:float,clock:float,distance:float,seen:bool,closing:float,running:bool,sensing:bool) -> void:
	elapsed=minf(86400.,elapsed+dt)
	visible_fox=seen
	var warning:=seen and distance<158.+(15. if running else 0.)
	var pressure:=seen and (distance<68. or (distance<107. and closing>28.) or (running and distance<135. and closing>50.))
	pressure_seconds=clampf(pressure_seconds+(dt if pressure else -2.*dt),0.,2.) if state=="observe" else 0.
	match state:
		"idle","forage","rest":
			if warning:enter("alert",clock)
			elif state=="idle" and elapsed>1.4+choice(3)*2.4:
				enter("forage" if choice(1)<.78 else "observe",clock)
			elif state=="forage" and elapsed>4.6+choice(5)*3.:
				enter("rest" if choice(2)<.28 else "idle",clock)
			elif state=="rest" and elapsed>3.+choice(4)*3.:enter("idle",clock)
		"alert":
			if elapsed>.65 and warning and distance<129.:enter("observe",clock)
			elif elapsed>1.7:enter("observe" if warning else "recover",clock)
		"observe":
			if pressure and pressure_seconds>(.65 if running else 1.15):enter("flee",clock)
			elif not warning and elapsed>1.8+choice(6):enter("recover",clock)
			elif warning and not pressure and elapsed>(4.5 if sensing else 3.5) and distance>141.:enter("recover",clock)
		"flee":
			if elapsed>.75 and (not seen or distance>172.):enter("recover",clock)
			elif elapsed>3.8:enter("recover",clock)
		"recover":
			if pressure and elapsed>1.4:enter("alert",clock)
			elif elapsed>2.2+choice(7) and (not seen or distance>168.):enter("forage",clock)
			elif warning and elapsed>3.2:enter("observe",clock)

func sees(fox:CharacterBody2D) -> bool:
	var query:=PhysicsRayQueryParameters2D.create(position+Vector2.UP*4.,fox.position+Vector2.UP*5.,1,[fox.get_rid(),get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func safe_direction(wanted:Vector2,retreat:bool,fox_position:Vector2) -> Vector2:
	var best:=Vector2.ZERO
	var score:=-INF
	for angle:float in [0.,.48,-.48,.96,-.96,1.43,-1.43,1.95,-1.95]:
		var dir:=wanted.rotated(angle)
		var endpoint:=position+dir*16.
		if endpoint.distance_to(C.HOME)>C.RANGE or test_move(global_transform,dir*16.):continue
		var rank:=dir.dot(wanted)
		if retreat:
			if endpoint.distance_to(fox_position)<position.distance_to(fox_position)-.5:continue
			# Prefer reachable root-side cover among similarly safe directions.
			rank-=endpoint.distance_to(Vector2(1150,920))*.0018
		if rank>score:
			score=rank
			best=dir
	return best

func advance(dt:float,clock:float,fox:CharacterBody2D,sensing:bool) -> void:
	var toward:=fox.position.direction_to(position)
	var distance:=fox.position.distance_to(position)
	var seen:=distance<225. and sees(fox)
	var closing:=fox.get_real_velocity().dot(toward)
	decide(dt,clock,distance,seen,closing,fox.get("motion")=="run",sensing)
	var wanted:=Vector2.ZERO
	var speed:=0.
	if state=="flee":
		wanted=toward if toward!=Vector2.ZERO else Vector2.RIGHT
		speed=94.*smoothstep(0.,.22,elapsed)*(.78+.22*cos(elapsed*12.))
	elif state=="forage" and elapsed<2.:
		var stop:Vector2=C.HOME+STOPS[mini(3,int(choice(8)*4.))]
		if position.distance_to(stop)>5.:
			wanted=position.direction_to(stop)
			speed=21.*smoothstep(0.,.28,elapsed)
	var dir:=safe_direction(wanted,state=="flee",fox.position) if speed>0. else Vector2.ZERO
	velocity=dir*speed
	move_and_slide()
	shifted=get_real_velocity().length()>1.
	if shifted and absf(dir.x)>.12:facing=signf(dir.x)
	elif state in ["alert","observe"] and seen and absf(toward.x)>.1:facing=-signf(toward.x)
	paint()

func paint() -> void:
	var pose:="idle0"
	match state:
		"alert":pose="alert0"
		"observe":pose="idle1"
		"flee":pose="jump0" if shifted else "alert0"
		"rest","recover":pose="rest0" if state=="rest" or elapsed<.8 else "idle0"
	if pose!=pose_key:
		pose_key=pose
		var layers:Dictionary=poses[pose]
		picture.texture=layers.color
		ink.set_shader_parameter("line_texture",layers.line)
		ink.set_shader_parameter("mask_texture",layers.mask)
	picture.scale=Vector2(facing*(-1. if pose=="idle1" else 1.),1.)*(60./135.)
	ink.set_shader_parameter("chew",sin(elapsed*11.)*.013 if state=="forage" and not shifted else 0.)
	ink.set_shader_parameter("twitch",.007*sin(elapsed*(4. if state=="alert" else 2.)))
	ink.set_shader_parameter("spring",.045*sin(elapsed*12.) if state=="flee" and shifted else 0.)
