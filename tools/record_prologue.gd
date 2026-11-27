extends SceneTree
var entry: Control
var began := false
var started := 0
var end_hold := 0.0
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	FileAccess.open("res://build/.gdignore",FileAccess.WRITE).close()
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	root.title="HUI-Prologue-Record"
	entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.force_prologue=true
	entry.prologue_state_path="user://prologue-record/viewed.cfg"
	root.add_child(entry)
	current_scene=entry
	entry.prologue.playing=false
	entry.prologue.persist_viewed=false
	await RenderingServer.frame_post_draw
	FileAccess.open("res://build/prologue-record-ready",FileAccess.WRITE).store_string("ready")
func _process(_delta: float) -> bool:
	if not is_instance_valid(entry):
		return false
	if not began and (OS.get_cmdline_user_args().has("--movie") or OS.get_cmdline_user_args().has("--preview") or FileAccess.file_exists("res://build/prologue-record-start")):
		began=true
		started=Time.get_ticks_msec()
		entry.prologue.playing=true
		print("PROLOGUE_RECORD START")
	if began:
		# Automated desktop recording can lose window focus to the recorder.
		if is_instance_valid(entry.prologue):
			entry.prologue._focused=true
		else:
			end_hold+=_delta
		if end_hold>=1.6 and not OS.get_cmdline_user_args().has("--preview"):
			print("PROLOGUE_PLAYBACK PASS wall_ms=%d mode=%s same_entry=true"%[Time.get_ticks_msec()-started,"movie" if OS.get_cmdline_user_args().has("--movie") else "realtime"])
			quit(0)
	return false
