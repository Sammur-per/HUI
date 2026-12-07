extends "res://scripts/ui/fox_world/r2c1/forest.gd"
const CONTACT:=preload("res://scripts/ui/fox_world/r2c2/water_contact.gd")
const LOWER:=.55
const LAPPING:=1.65
const RISE:=.55
var sip:Dictionary={}
var sip_time:=0.
var water_voice:=AudioStreamPlayer2D.new()
var drink_voice:=AudioStreamPlayer2D.new()
var drink_sound:AudioStream
var touch_sound:AudioStream
var listener:=AudioListener2D.new()
var drink_button:=TouchAction.new()
var last_touch:Dictionary={}

func _ready()->void:
	await super._ready()
	if not resident_ready:return
	player.pigment.shader=preload("res://scripts/ui/fox_world/r2c2/drink.gdshader")
	player.update_layers()
	player.add_child(listener)
	listener.make_current()
	water_voice.max_distance=380.
	water_voice.volume_db=-11.
	add_child(water_voice)
	drink_voice.max_distance=water_voice.max_distance
	drink_voice.volume_db=water_voice.volume_db
	add_child(drink_voice)
	drink_sound=manager._pack.get_audio("hui.m4b.audio.nature.fox_drink.v1")
	touch_sound=manager._pack.get_audio("hui.m4b.audio.nature.water_drop.v1")
	drink_button.action_icon=preload("res://assets/ui/knowledge_hud/drink.svg")
	drink_button.caption="饮水"
	drink_button.size=Vector2(104,48)
	overlay.add_child(drink_button)
	overlay.buttons["drink"]=drink_button
	drink_button.activated.connect(func():perform_action("drink"))
	overlay.layout_controls()

func first_memory(tag:String,point:Vector2)->void:
	var id:String=_placement("stream").entity_instance_id
	var prefix:=tag+"@"
	for row:Dictionary in exploration.snapshot().experience_records:
		if row.entity_instance_id==id and str(row.description).begins_with(prefix):return
	exploration.note_witnessed_once(id,prefix+JSON.stringify([point.x,point.y],"",false,true))

func has_record_space(tag:String,id:String)->bool:
	var rows:Array=exploration.snapshot().experience_records
	var needed:=1
	for row:Dictionary in rows:
		if row.entity_instance_id==id and str(row.description).begins_with(tag+"@"):
			needed=0
			break
	if tag=="touch_water" and not exploration.has_contact(id,tag):needed+=1
	return rows.size()+needed<=2048

func sound_at(clip:AudioStream,point:Vector2)->void:
	var voice:=drink_voice if clip==drink_sound else water_voice
	voice.stop()
	voice.global_position=point
	voice.stream=clip
	if clip:voice.play()

func water_action(verb:String,requested:Variant=null)->Dictionary:
	if not resident_ready or paused_world or knowledge_open or _closing:return {"ok":false,"reason":"paused"}
	if not sip.is_empty():return {"ok":false,"reason":"drinking"}
	var hit:=CONTACT.resolve(self,requested)
	if not hit.ok:return hit
	if stationary_seconds<float(_tuning.dwell_seconds) or Input.get_vector("ui_left","ui_right","ui_up","ui_down")!=Vector2.ZERO:return {"ok":false,"reason":"moving"}
	if not has_record_space(verb,_placement("stream").entity_instance_id):
		message="经历记录已满"
		return {"ok":false,"reason":"journal_full"}
	cancel_inspection()
	var point:Vector2=hit.point
	if absf(point.x-player.position.x)>1.:player.direction=signf(point.x-player.position.x)
	if verb=="drink":
		sip=hit
		sip_time=0.
		player.respond("interact")
		player.action_left=LOWER+LAPPING+RISE
	else:
		if not stream.touch_world(point):return {"ok":false,"reason":"outside_mask"}
		last_touch=hit
		sound_at(touch_sound,point)
		exploration.mark_contact(_placement("stream").entity_instance_id,"touch_water")
		first_memory("touch_water",point)
		player.respond("interact")
		_update_visuals()
	return hit

func finish_sip(completed:bool)->void:
	if sip.is_empty():return
	if completed:
		if has_record_space("drink",_placement("stream").entity_instance_id):first_memory("drink",sip.point)
		else:message="经历记录已满，本次饮水未记入手记"
	drink_voice.stop()
	sip.clear()
	player.action_left=0.
	player.pigment.set_shader_parameter("lower_head",0.)
	player.pigment.set_shader_parameter("lap",0.)

func set_paused(value:bool)->void:
	if value:
		water_voice.stop()
		drink_voice.stop()
		finish_sip(false)
	super.set_paused(value)

func perform_action(verb:String)->Dictionary:
	if verb in ["touch_water","drink"]:return water_action(verb)
	if verb in ["exit","observe","listen","sniff","knowledge"]:finish_sip(false)
	return super.perform_action(verb)

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R:
		perform_action("drink")
		return
	var tap:bool=(event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed and not event.canceled)
	if tap and play_ready and not overlay.blocks_point(event.position):
		var point:Vector2=get_viewport().canvas_transform.affine_inverse()*event.position
		if stream.water_contains(point):
			water_action("touch_water",point)
			return
	super._unhandled_input(event)

func _physics_process(delta:float)->void:
	super._physics_process(delta)
	if sip.is_empty():return
	if paused_world or knowledge_open or _closing or Input.get_vector("ui_left","ui_right","ui_up","ui_down")!=Vector2.ZERO or not CONTACT.resolve(self,sip.point).ok:
		finish_sip(false)
		return
	var before:=sip_time
	sip_time+=delta
	if before<LOWER and sip_time>=LOWER:
		sound_at(drink_sound,sip.point)
		stream.touch_world(sip.point)
	if before<LOWER+LAPPING and sip_time>=LOWER+LAPPING:drink_voice.stop()
	var depth:=smoothstep(0.,LOWER,sip_time)*(1.-smoothstep(LOWER+LAPPING,LOWER+LAPPING+RISE,sip_time))
	var lap_phase:=clampf((sip_time-LOWER)/LAPPING,0.,1.)
	player.pigment.set_shader_parameter("lower_head",depth)
	player.pigment.set_shader_parameter("lap",sin(lap_phase*TAU*4.)*sin(lap_phase*PI))
	if sip_time>=LOWER+LAPPING+RISE:finish_sip(true)
