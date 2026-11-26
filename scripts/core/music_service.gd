extends Node
## Persistent two-voice music mixer. Uses the existing Master volume preference.
const TRACKS := {
	"entrance": preload("res://assets/audio/music/prologue.ogg"),
	"navigation": preload("res://assets/audio/music/navigation.ogg")}
const CROSSFADE := 1.8
var current_theme := ""
var players: Array[AudioStreamPlayer] = []
var _themes: Array[String] = ["",""]
var _offsets: Dictionary = {}
var _active := -1
var _fade: Tween
var _backgrounded := false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player:=AudioStreamPlayer.new()
		player.name="MusicVoice%d"%i
		player.bus="Master"
		player.process_mode=Node.PROCESS_MODE_ALWAYS
		player.volume_linear=0.0
		add_child(player)
		players.append(player)

func play_theme(theme: String,fade_seconds := CROSSFADE) -> void:
	if not TRACKS.has(theme) or theme==current_theme:
		return
	# A Dummy backend has no audio device. Avoid leaving an unconsumed Vorbis
	# decoder in its mixer queue during fast headless shutdown. Device-backed
	# playback and crossfades are verified separately using captured mixed PCM.
	if AudioServer.get_driver_name()=="Dummy":
		return
	_kill_fade()
	_remember_positions()
	var incoming:=0 if _active!=0 else 1
	# Reuse a voice that is already fading out, preserving the musical position.
	for i in 2:
		if _themes[i]==theme and players[i].playing:
			incoming=i
			break
	var voice:=players[incoming]
	if _themes[incoming]!=theme or not voice.playing:
		voice.stop()
		var stream:=TRACKS[theme].duplicate() as AudioStreamOggVorbis
		stream.loop=true
		voice.stream=stream
		voice.volume_linear=0.0
		voice.play(float(_offsets.get(theme,0.0)))
		_themes[incoming]=theme
	voice.stream_paused=_backgrounded
	current_theme=theme
	_active=incoming
	_fade=create_tween().set_parallel(true)
	_fade.set_speed_scale(0.0 if _backgrounded else 1.0)
	for i in 2:
		var target:=1.0 if i==incoming else 0.0
		_fade.tween_property(players[i],"volume_linear",target,maxf(fade_seconds,0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.chain().tween_callback(_retire_silent_voices)

func silence(fade_seconds := CROSSFADE) -> void:
	if current_theme.is_empty():
		return
	_kill_fade()
	_remember_positions()
	current_theme=""
	_active=-1
	_fade=create_tween().set_parallel(true)
	_fade.set_speed_scale(0.0 if _backgrounded else 1.0)
	for voice in players:
		_fade.tween_property(voice,"volume_linear",0.0,maxf(fade_seconds,0.01))
	_fade.chain().tween_callback(_retire_silent_voices)

func _retire_silent_voices() -> void:
	for i in 2:
		if i!=_active:
			if players[i].playing:
				_offsets[_themes[i]]=players[i].get_playback_position()
			players[i].stop()
			players[i].volume_linear=0.0

func _remember_positions() -> void:
	for i in 2:
		if players[i].playing:
			_offsets[_themes[i]]=players[i].get_playback_position()

func _kill_fade() -> void:
	if _fade!=null and _fade.is_valid():
		_fade.kill()
	_fade=null

func _exit_tree() -> void:
	_kill_fade()
	for voice in players:
		voice.stop()
		voice.stream=null

func set_backgrounded(value: bool) -> void:
	_backgrounded=value
	for voice in players:
		voice.stream_paused=value
	if _fade!=null and _fade.is_valid():
		_fade.set_speed_scale(0.0 if value else 1.0)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		set_backgrounded(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		set_backgrounded(false)
