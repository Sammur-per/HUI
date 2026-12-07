extends Node

signal before_save

const VERSION := 5
const StateScript = preload("res://scripts/core/world_state.gd")
var world: Node
var save_path := "user://save.json"
var _busy := false
var _autosave_enabled := false

func _ready() -> void:
	configure(get_node("/root/WorldState"))

func configure(state: Node, path := "user://save.json") -> void:
	if is_instance_valid(world) and world.act_changed.is_connected(_on_act_changed):
		world.act_changed.disconnect(_on_act_changed)
	world = state
	save_path = path
	_autosave_enabled = false
	world.act_changed.connect(_on_act_changed)

func new_game() -> bool:
	if _busy:
		_diagnostic("reentrant new game rejected")
		return false
	world.reset()
	_autosave_enabled = true
	return save_game()

func peek_save() -> Dictionary:
	var primary := _read(save_path)
	if primary.ok:
		return primary
	if FileAccess.file_exists(save_path):
		return {"ok": false}
	var backup := _read(save_path + ".bak")
	return backup if backup.ok else {"ok": false}

func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "file unreadable"}
	var text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "reason": "invalid JSON"}
	var envelope: Variant = parser.data
	if not StateScript.exact_keys(envelope, ["version", "state"]):
		return {"ok": false, "reason": "invalid envelope"}
	if not StateScript.integer(envelope.version, 1, VERSION):
		return {"ok": false, "reason": "unsupported version"}
	if int(envelope.version) == 1:
		envelope.state = world.migrate_v1(envelope.state)
	elif int(envelope.version) == 2:
		envelope.state = world.migrate_v2(envelope.state)
	elif int(envelope.version) == 3:
		envelope.state = world.migrate_v3(envelope.state)
	elif int(envelope.version) == 4:
		envelope.state = world.migrate_v4(envelope.state)
	if not world.validate_snapshot(envelope.state):
		return {"ok": false, "reason": "invalid state fields or values"}
	return {"ok": true, "state": envelope.state, "version": int(envelope.version)}

func _diagnostic(message: String) -> void:
	push_warning("HUI_SAVE " + message)

func load_game() -> bool:
	if _busy:
		_diagnostic("reentrant load rejected")
		return false
	_autosave_enabled = true
	# A missing primary plus a valid backup can follow an interrupted promotion.
	if not FileAccess.file_exists(save_path) and FileAccess.file_exists(save_path + ".bak"):
		var backup := _read(save_path + ".bak")
		if backup.ok and DirAccess.copy_absolute(save_path + ".bak", save_path) == OK:
			_diagnostic("recovered interrupted save from backup")
	if not FileAccess.file_exists(save_path):
		new_game()
		return false
	var result := _read(save_path)
	if result.ok:
		world.restore(result.state)
		if result.version < VERSION:
			print("HUI_SAVE migrating version ", result.version, " to ", VERSION)
			save_game()
		print("HUI_SAVE loaded act=", world.get_act(), " position=", world.get_player_position(), " events=", world.get_event_log().size())
		return true
	var quarantine := save_path + ".corrupt." + str(Time.get_unix_time_from_system()) + "." + str(Time.get_ticks_usec())
	if DirAccess.rename_absolute(save_path, quarantine) != OK:
		_diagnostic("cannot preserve invalid save; original kept, new game in memory")
		world.reset()
		_autosave_enabled = false
		return false
	_diagnostic(result.reason + "; preserved invalid save, starting new game")
	new_game()
	return false

func _fail_save(message: String) -> bool:
	_busy = false
	_diagnostic(message)
	return false

func save_game() -> bool:
	if _busy:
		_diagnostic("reentrant save rejected")
		return false
	_busy = true
	before_save.emit()
	var state: Dictionary = world.snapshot()
	if not world.validate_snapshot(state):
		return _fail_save("invalid current state; existing save kept")
	var parent := save_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(parent) != OK:
		return _fail_save("cannot create save directory; existing save kept")
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _fail_save("cannot write temporary save; existing save kept")
	file.store_string(JSON.stringify({"version": VERSION, "state": state}, "", true, true))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or not _read(temp).ok:
		return _fail_save("temporary save failed verification; existing save kept")
	var backup := save_path + ".bak"
	var moved_primary := false
	if FileAccess.file_exists(save_path):
		if not _read(save_path).ok:
			return _fail_save("existing primary changed or corrupted; original kept for load recovery")
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
			return _fail_save("cannot rotate backup; existing save kept")
		if DirAccess.rename_absolute(save_path, backup) != OK:
			return _fail_save("cannot rotate primary; existing save kept")
		moved_primary = true
	if DirAccess.rename_absolute(temp, save_path) != OK:
		if moved_primary and DirAccess.rename_absolute(backup, save_path) != OK:
			_diagnostic("primary rollback failed; valid backup retained")
		return _fail_save("cannot promote temporary save")
	_busy = false
	_autosave_enabled = true
	print("HUI_SAVE saved act=", world.get_act(), " position=", world.get_player_position(), " events=", world.get_event_log().size())
	return true

func clear_save() -> bool:
	if _busy:
		return false
	_autosave_enabled = false
	var success := true
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			success = false
	if not success:
		_diagnostic("cannot clear all save files")
	return success

func _on_act_changed(_act: int) -> void:
	if _autosave_enabled:
		save_game()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and _autosave_enabled and is_instance_valid(world):
		save_game()
