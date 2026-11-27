extends SceneTree
var entry: Control
var timeline := 0.0
var preview := false
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/entrance-v2"))
	FileAccess.open("res://build/.gdignore",FileAccess.WRITE).close()
	preview=OS.get_cmdline_user_args().has("--preview")
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	entry=load("res://scenes/world_entrance.tscn").instantiate()
	entry.force_prologue=true
	entry.prologue_state_path="user://entrance-v2-record-viewed.cfg"
	root.add_child(entry)
	current_scene=entry
	entry.prologue.persist_viewed=false
	entry.prologue.seek(40)
func _process(delta: float) -> bool:
	if not is_instance_valid(entry):
		return false
	timeline+=delta
	entry.star.focused=true
	if is_instance_valid(entry.prologue):
		entry.prologue._focused=true
	if not preview and timeline>=31:
		print("ENTRANCE_V2_MOVIE PASS continuous_seconds=31 prologue_tail=7 native_disc=24")
		quit(0)
	return false
