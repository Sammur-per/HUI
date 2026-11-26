extends SceneTree
var assertions := 0
var failures: Array[String] = []
var force_foreground := true
func _initialize() -> void:
	call_deferred("_run")
func _process(_delta: float) -> bool:
	if force_foreground and root.has_node("MusicService"):
		root.get_node("MusicService").set_backgrounded(false)
	return false
func check(value: bool,message: String) -> void:
	assertions+=1
	if not value:
		failures.append(message)
		push_error(message)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/music-qa"))
	FileAccess.open("res://build/.gdignore",FileAccess.WRITE).close()
	var music=root.get_node("MusicService")
	check(AudioServer.get_driver_name()!="Dummy","Real audio backend required for playback verification")
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=30.0
	AudioServer.add_bus_effect(0,capture)
	var entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.force_prologue=true
	root.add_child(entry)
	current_scene=entry
	entry.prologue.persist_viewed=false
	await create_timer(2.1).timeout
	check(music.current_theme=="entrance","First track starts with prologue")
	check(music.players[music._active].playing,"Actual entrance voice playing")
	check(absf(music.players[music._active].stream.get_length()-238.2)<0.1,"Trimmed entrance stream decodes")
	var voice_id: int=music.players[music._active].get_instance_id()
	entry.prologue.finish(true)
	await process_frame
	check(music.players[music._active].get_instance_id()==voice_id and music.current_theme=="entrance","Skipping prologue preserves music through star chart")
	entry.enter.pressed.emit()
	var deadline:=Time.get_ticks_msec()+8000
	while music.current_theme!="navigation" and Time.get_ticks_msec()<deadline:
		await process_frame
	check(music.current_theme=="navigation","Native Enter transitions to second track")
	check(music.players[0].playing and music.players[1].playing,"Two voices overlap during crossfade")
	await create_timer(2.0).timeout
	check(music.players[music._active].playing and not music.players[1-music._active].playing,"Old voice retired after crossfade")
	var position: float=music.players[music._active].get_playback_position()
	music.play_theme("navigation")
	check(music.players[music._active].get_playback_position()>=position-0.05,"Repeated page requests do not restart music")
	await create_timer(1.5).timeout
	# Record actual mixed PCM from the audio engine, not a synthetic file splice.
	var samples:=capture.get_buffer(capture.get_frames_available())
	var bytes:=PackedByteArray()
	bytes.resize(samples.size()*4)
	var peak:=0.0
	for i in samples.size():
		peak=maxf(peak,maxf(absf(samples[i].x),absf(samples[i].y)))
		bytes.encode_s16(i*4,int(clampf(samples[i].x,-1,1)*32767))
		bytes.encode_s16(i*4+2,int(clampf(samples[i].y,-1,1)*32767))
	check(samples.size()>48000 and peak>0.005,"Actual decoded mixed audio is non-silent")
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=AudioServer.get_mix_rate()
	wav.stereo=true
	wav.data=bytes
	check(wav.save_to_wav("res://build/music-qa/actual-transition.wav")==OK,"Saved actual engine audio preview")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	force_foreground=false
	music.set_backgrounded(true)
	check(music.players[music._active].stream_paused,"Backgrounding pauses music")
	music.set_backgrounded(false)
	force_foreground=true
	check(not music.players[music._active].stream_paused,"Foreground resumes music")
	var old_volume:=AudioServer.get_bus_volume_linear(0)
	AudioServer.set_bus_volume_linear(0,0.2)
	check(music.players[0].bus==music.BUS and music.players[1].bus==music.BUS and AudioServer.get_bus_send(AudioServer.get_bus_index(music.BUS))=="Master" and is_equal_approx(AudioServer.get_bus_volume_linear(0),0.2),"Existing Master volume controls both tracks")
	AudioServer.set_bus_volume_linear(0,old_volume)
	music.silence(0.15)
	await create_timer(0.25).timeout
	check(not music.players[0].playing and not music.players[1].playing,"World entry can fade menu music to silence")
	music.play_theme("navigation",0.1)
	await create_timer(0.15).timeout
	check(music.current_theme=="navigation" and music.players[music._active].get_playback_position()>=position,"Navigation music resumes from saved position")
	music.play_theme("entrance",0.05)
	music.players[music._active].seek(238.05)
	await create_timer(0.4).timeout
	check(music.players[music._active].playing and music.players[music._active].get_playback_position()<1,"Native loop wraps entrance track")
	music.play_theme("navigation",0.05)
	music.players[music._active].seek(247.15)
	await create_timer(0.4).timeout
	check(music.players[music._active].playing and music.players[music._active].get_playback_position()<1,"Native loop wraps navigation track")
	music.toggle_button.pressed.emit()
	check(not music.enabled and AudioServer.is_bus_mute(AudioServer.get_bus_index(music.BUS)),"Music icon mutes only music bus")
	var saved:=ConfigFile.new()
	check(saved.load(music.preference_path)==OK and not saved.get_value("music","enabled",true),"Off preference saved")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/music-qa/toggle-off.png")
	music.play_theme("entrance",0.05)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(music.BUS)),"Track change cannot undo mute")
	music.toggle_button.pressed.emit()
	check(music.enabled and not AudioServer.is_bus_mute(AudioServer.get_bus_index(music.BUS)),"Music icon restores playback")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/music-qa/toggle-on.png")
	print("MUSIC_TEST %s assertions=%d capture_frames=%d peak=%.4f driver=%s"%["PASS" if failures.is_empty() else "FAIL",assertions,samples.size(),peak,AudioServer.get_driver_name()])
	quit(0 if failures.is_empty() else 1)
