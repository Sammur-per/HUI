extends Node

signal before_save

const VERSION := 5
const StateScript = preload("res://scripts/core/world_state.gd")
var world: Node
var save_path := "user://save.json"
var read_only := false
var _busy := false
var _autosave_enabled := false
var _autosave_before_tx := false

func _ready() -> void:
	configure(get_node("/root/WorldState"))

func configure(state: Node, path := "user://save.json") -> void:
	if is_instance_valid(world) and world.act_changed.is_connected(_on_act_changed):
		world.act_changed.disconnect(_on_act_changed)
	world = state
	save_path = path
	read_only = false
	_autosave_enabled = false
	world.act_changed.connect(_on_act_changed)

func new_game() -> bool:
	if _busy:
		_diagnostic("reentrant new game rejected")
		return false
	if _protect_future():
		return false
	world.reset()
	_autosave_enabled = true
	return save_game()

func peek_save() -> Dictionary:
	var primary := _read(save_path)
	var backup := _read(save_path + ".bak")
	read_only = primary.status == "future" or backup.status == "future" or _read(save_path + ".tmp").status == "future"
	if read_only:
		_autosave_enabled = false
		return {"ok": false, "status": "future", "reason": "newer save version; writes blocked"}
	if primary.ok:
		return primary
	if backup.ok:
		if primary.status != "missing" and not _preserve(save_path, ".corrupt."):
			return {"ok": false, "status": "corrupt", "recovery_failed": true}
		if DirAccess.copy_absolute(save_path + ".bak", save_path) != OK:
			return {"ok": false, "status": "corrupt", "recovery_failed": true}
		backup.recovered = true
		return backup
	return {"ok": false, "status": "missing" if primary.status == "missing" and backup.status == "missing" else "corrupt"}

func _protect_future() -> bool:
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if _read(path).status == "future":
			read_only = true
			_autosave_enabled = false
			_diagnostic("future version kept; writes and clearing blocked")
			return true
	read_only = false
	return false

func _preserve(path: String, suffix: String) -> bool:
	var target := path + suffix + str(Time.get_unix_time_from_system()) + "." + str(Time.get_ticks_usec())
	if DirAccess.rename_absolute(path, target) != OK:
		_diagnostic("cannot preserve file; original kept: " + path)
		return false
	return true

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "status": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "status": "corrupt", "reason": "file unreadable"}
	var text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "status": "corrupt", "reason": "invalid JSON"}
	var envelope: Variant = parser.data
	if envelope is Dictionary and StateScript.integer(envelope.get("version"), VERSION + 1, 2147483647):
		return {"ok": false, "status": "future", "reason": "newer save version"}
	if not StateScript.exact_keys(envelope, ["version", "state"]):
		return {"ok": false, "status": "corrupt", "reason": "invalid envelope"}
	if not StateScript.integer(envelope.version, 1, VERSION):
		return {"ok": false, "status": "corrupt", "reason": "unsupported version"}
	if int(envelope.version) == 1:
		envelope.state = world.migrate_v1(envelope.state)
	elif int(envelope.version) == 2:
		envelope.state = world.migrate_v2(envelope.state)
	elif int(envelope.version) == 3:
		envelope.state = world.migrate_v3(envelope.state)
	elif int(envelope.version) == 4:
		envelope.state = world.migrate_v4(envelope.state)
	if not world.validate_snapshot(envelope.state):
		return {"ok": false, "status": "corrupt", "reason": "invalid state fields or values"}
	return {"ok": true, "status": "valid", "state": envelope.state, "version": int(envelope.version)}

func _diagnostic(message: String) -> void:
	push_warning("HUI_SAVE " + message)

func load_game() -> bool:
	if _busy:
		_diagnostic("reentrant load rejected")
		return false
	var result := peek_save()
	if result.status == "future" or result.get("recovery_failed", false):
		_autosave_enabled = false
		return false
	if result.status == "missing":
		new_game()
		return false
	if result.ok:
		world.restore(result.state)
		_autosave_enabled = true
		if result.version < VERSION:
			print("HUI_SAVE migrating version ", result.version, " to ", VERSION)
			save_game()
		print("HUI_SAVE loaded act=", world.get_act(), " position=", world.get_player_position(), " events=", world.get_event_log().size())
		return true
	if not clear_save():
		_diagnostic("cannot preserve invalid save; original kept, new game in memory")
		world.reset()
		_autosave_enabled = false
		return false
	_diagnostic("preserved invalid save, starting new game")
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
	if _protect_future():
		return false
	_busy = true
	before_save.emit()
	if _protect_future():
		return _fail_save("future version appeared during save; original kept")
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
		if FileAccess.file_exists(backup) and not _preserve(backup, ".preserved."):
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
	if _busy or _protect_future():
		return false
	_autosave_enabled = false
	# Preserve unreadable originals and backup generations before removing active files.
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		var result := _read(path)
		if result.status == "corrupt" and not _preserve(path, ".corrupt."):
			return false
		if path == save_path + ".bak" and result.ok and not _preserve(path, ".preserved."):
			return false
	var success := true
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			success = false
	if not success:
		_diagnostic("cannot clear all save files")
	return success

func has_future_files() -> bool:
	# Pure query: does any journey generation belong to a newer version?
	for path in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if _read(path).status == "future":
			return true
	return false

func begin_transaction() -> void:
	# Silence autosave while a multi-layer clear is being staged.
	_autosave_before_tx = _autosave_enabled
	_busy = true
	_autosave_enabled = false

func end_transaction() -> void:
	_busy = false
	_autosave_enabled = _autosave_before_tx

func mark_cleared() -> void:
	# Called after a committed clear so nothing recreates the journey file.
	_busy = false
	_autosave_enabled = false
	read_only = false

func stage_clear(tag: String) -> Dictionary:
	# Stage only the active generations. .corrupt./.preserved. copies stay on disk.
	var records: Array = []
	for path in [save_path, save_path + ".tmp", save_path + ".bak"]:
		if FileAccess.file_exists(path):
			records.append([path, _read(path).status])
	return StorageTx.stage(records, tag)

func commit_clear(pairs: Array, tag: String) -> Dictionary:
	# Unreadable originals become quarantine copies; a valid previous generation is
	# kept for manual recovery. Both are the approved clear-all contract.
	var suffixes := {}
	var backup := save_path + ".bak"
	for pair in pairs:
		var original: String = pair[0]
		var status: String = pair[2]
		if status == "corrupt":
			suffixes[original] = ".corrupt."
		elif status == "valid" and original == backup:
			suffixes[original] = ".preserved."
	return StorageTx.commit(pairs, tag, suffixes)

func _on_act_changed(_act: int) -> void:
	if _autosave_enabled:
		save_game()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and _autosave_enabled and is_instance_valid(world):
		save_game()
