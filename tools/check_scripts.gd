extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var paths: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build/check-script-paths.json"))
	if not paths is Array:
		push_error("Missing script check manifest")
		quit(1)
		return
	for path in paths:
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			push_error("Cannot parse GDScript: " + str(path))
			quit(1)
			return
	print("HUI_SCRIPT_CHECK PASS scripts=", paths.size())
	quit(0)
