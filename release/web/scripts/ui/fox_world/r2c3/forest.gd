extends "res://scripts/ui/fox_world/r2c2/forest.gd"

# Each emitter has one voice. Beds loop; calls and rustles leave gaps.
const SOURCES := {
	"creek.shallows":{"kind":"creek","entity":"creek.b1_creek_audio_01","at":Vector2(1735,850),"asset":"hui.m4b.audio.nature.creek_flow.v1","range":560.,"db":13.,"rms_db":-51.5,"atten":1.3,"pan":1.7,"gap":0.},
	"creek.canopy_call":{"kind":"bird","entity":"creek.r_018","at":Vector2(930,780),"asset":"hui.m4b.audio.nature.bird_call.v1","range":450.,"db":-10.,"rms_db":-19.4,"atten":1.1,"pan":2.4,"gap":6.4},
	"creek.wind_gap":{"kind":"wind","entity":"creek.b1_forest_audio_01","at":Vector2(720,1020),"asset":"hui.m4b.audio.nature.forest_wind.v1","range":680.,"db":-10.,"rms_db":-31.1,"atten":1.4,"pan":.9,"gap":0.},
	"creek.shrub_leaves":{"kind":"leaves","entity":"creek.r_039","at":Vector2(652,753),"asset":"hui.m4b.audio.nature.leaves_rustle.v1","range":260.,"db":-10.,"rms_db":-28.5,"atten":1.6,"pan":1.8,"gap":9.}
}
var sound_sites:Dictionary={}
func configure_sound_sites()->Dictionary:return SOURCES

var emitters:Dictionary={}
var auditory_target:=""
var attention:=0.
var hearings:Dictionary={}
var check_in:=0.

func _build_descriptors()->void:
	super._build_descriptors()
	# Meadow-edge plate behind the solid western boundary; keep its sprite and save identity.
	descriptors.erase("creek.r_028")

func _ready()->void:
	await super._ready()
	if not resident_ready:return
	sound_sites=configure_sound_sites()
	for id:String in sound_sites:
		var spec:Dictionary=sound_sites[id]
		if descriptors.has(spec.entity):descriptors[spec.entity].senses.erase("hearing")
		var clip:AudioStream=manager._pack.get_audio(spec.asset,spec.gap==0.)
		if not clip:
			push_error("Missing registered forest audio: "+id)
			continue
		var voice:=AudioStreamPlayer2D.new()
		voice.position=spec.at
		voice.stream=clip
		voice.max_distance=spec.range
		voice.attenuation=spec.atten
		voice.panning_strength=spec.pan
		voice.volume_db=spec.db
		add_child(voice)
		emitters[id]={"voice":voice,"wait":0.,"blocked":false}
		if exploration.heard_source(spec.entity,id):hearings[id]=true

func detach_source(id:String)->void:
	if emitters.has(id):
		var voice:AudioStreamPlayer2D=emitters[id].voice
		voice.stop()
		voice.queue_free()
		emitters.erase(id)
	if auditory_target==id:
		auditory_target=""
		attention=0.
		player.sensing=""

func perform_action(verb:String)->Dictionary:
	if verb!="listen":return super.perform_action(verb)
	if not resident_ready or paused_world or knowledge_open or not sip.is_empty() or not inspection.is_empty():
		return {"ok":false,"reason":"busy"}
	if gesture.owner!=-999:return {"ok":false,"reason":"gesture_owned"}
	gesture.toggled=not (mode=="hearing" and gesture.active)
	mode="hearing"
	gesture.resume()
	return {"ok":true,"active":gesture.active}

func set_paused(value:bool)->void:
	super.set_paused(value)
	for entry:Dictionary in emitters.values():entry.voice.stream_paused=value
	if value:
		attention=0.
		auditory_target=""

func _physics_process(delta:float)->void:
	super._physics_process(delta)
	if not resident_ready or paused_world:return
	if knowledge_open:
		for entry:Dictionary in emitters.values():entry.voice.stream_paused=true
		attention=0.
		auditory_target=""
		return
	check_in-=delta
	var sample_rays:=check_in<=0.
	if sample_rays:check_in=.18
	var best:=""
	var highest:=0.
	for id:String in emitters:
		var entry:Dictionary=emitters[id]
		var spec:Dictionary=sound_sites[id]
		var voice:AudioStreamPlayer2D=entry.voice
		voice.stream_paused=false
		var distance:float=player.position.distance_to(voice.position)
		if distance>=spec.range:
			if spec.gap==0.:entry.wait=0.
			if voice.playing:voice.stop()
			continue
		if sample_rays:
			entry.blocked=not _line_clear(player.position,voice.position,spec.entity)
		voice.volume_db=move_toward(voice.volume_db,float(spec.db)-(5. if entry.blocked else 0.),delta*18.)
		entry.wait=maxf(0.,entry.wait-delta)
		if not voice.playing and entry.wait<=0.:
			voice.play()
			entry.wait=voice.stream.get_length()+float(spec.gap)
		var proximity:=1.-distance/float(spec.range)
		var score:=pow(proximity,voice.attenuation)*db_to_linear(voice.volume_db+float(spec.rms_db))
		if voice.playing and proximity>.22 and score>highest:
			best=id
			highest=score
	var listening:bool=gesture.active and mode=="hearing" and sip.is_empty() and inspection.is_empty() and player.action_left<=0.
	if not listening or best=="":
		auditory_target=""
		attention=0.
		if mode=="hearing":player.sensing=""
		return
	if best!=auditory_target:
		auditory_target=best
		attention=0.
	attention+=delta
	var dx:float=emitters[best].voice.position.x-player.position.x
	if actual_speed<1. and absf(dx)>2. and Input.get_vector("ui_left","ui_right","ui_up","ui_down")==Vector2.ZERO:
		player.direction=signf(dx)
	if attention>=.65 and not hearings.has(best):
		var entity:String=sound_sites[best].entity
		if exploration.hear_source_once(entity,best):hearings[best]=true

# After a successful save, release voices while the audio server is still mixing.
func _finish_exit()->void:
	if is_queued_for_deletion():return
	var tree:=get_tree()
	var playbacks:Array[WeakRef]=[]
	var voices:Array[AudioStreamPlayer2D]=[water_voice,drink_voice]
	for entry:Dictionary in emitters.values():
		voices.append(entry.voice)
	for voice in voices:
		if voice.has_stream_playback():
			playbacks.append(weakref(voice.get_stream_playback()))
		voice.stop()
		voice.stream=null
	listen_audio.stop()
	listen_audio.stream=null
	emitters.clear()
	process_mode=Node.PROCESS_MODE_DISABLED
	queue_free()
	_wait_for_audio_exit(tree,weakref(self),playbacks,home_after_release())

func home_after_release()->bool:
	return false

static func _wait_for_audio_exit(tree:SceneTree,scene:WeakRef,playbacks:Array[WeakRef],home:=false)->void:
	var started:=Time.get_ticks_msec()
	while true:
		await tree.process_frame
		var remaining:=0
		for playback in playbacks:
			if playback.get_ref()!=null:remaining+=1
		if scene.get_ref()==null and remaining==0:break
		if Time.get_ticks_msec()-started>2000:
			push_warning("Forest audio shutdown timed out: playbacks=%d"%remaining)
			break
	print("FOREST_AUDIO_EXIT nodes=",tree.get_node_count()," watched=",playbacks.size()," elapsed_ms=",Time.get_ticks_msec()-started)
	if home:tree.change_scene_to_file("res://scenes/app.tscn")
	else:tree.quit()
