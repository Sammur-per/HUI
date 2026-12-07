class_name FoxWorldSaveStore
extends RefCounted
## Independent storage. Never configures or calls the old SaveService.
const VERSION := 1
const BASE := "user://fox_world_m5/"
const MAX_BYTES := 2097152
var session: FoxWorldSession
var read_only := false
var last_result: Dictionary = {}
var _path := ""
var _busy := false

func _init(owner_session: FoxWorldSession, slot := "development", subdirectory := "") -> void:
	session = owner_session
	var slot_pattern := RegEx.create_from_string("^[a-z0-9_-]{1,48}$")
	var folder_pattern := RegEx.create_from_string("^[a-z0-9_/-]{0,100}$")
	if slot_pattern.search(slot) == null or folder_pattern.search(subdirectory) == null or ".." in subdirectory or subdirectory.begins_with("/"):
		read_only = true
		last_result = {"ok": false, "status": "invalid_path"}
		return
	var folder := BASE + subdirectory
	_path = folder.path_join(slot + ".json")

func get_save_path() -> String:
	return _path

func _finish(ok: bool, status: String, details: Dictionary = {}) -> bool:
	_busy = false
	last_result = details.duplicate(true)
	last_result.ok = ok
	last_result.status = status
	return ok

func _read(path: String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):
		return {"status": "protected", "reason": "directory blocks file path"}
	if not FileAccess.file_exists(path):
		return {"status": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "protected", "reason": "unreadable file"}
	if file.get_length() > MAX_BYTES:
		return {"status": "protected", "reason": "size exceeds bounded reader"}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {"status": "invalid", "reason": "invalid JSON"}
	var value: Variant = parser.data
	if value is Dictionary:
		if _future(value.get("version")):
			return {"status": "future"}
		if value.get("state") is Dictionary and _future(value.state.get("schema_version")):
			return {"status": "future"}
	var errors := FoxWorldContracts.schema_errors(value, session.contracts.schemas.save, "save")
	if not errors.is_empty():
		return {"status": "invalid", "reason": "invalid envelope schema"}
	if not session.contracts.validate_session(value.state).is_empty():
		return {"status": "invalid", "reason": "invalid session references"}
	return {"status": "valid", "state": value.state}

static func _future(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value > VERSION

func _family() -> Dictionary:
	var result: Dictionary = {}
	for suffix: String in ["", ".bak", ".tmp"]:
		result[suffix] = _read(_path + suffix)
	return result

func _protected_family(family: Dictionary) -> bool:
	for suffix: String in family:
		if family[suffix].status in ["future", "protected"]:
			read_only = true
			_finish(false, "future_protected" if family[suffix].status == "future" else "io_protected", {"suffix": suffix})
			return true
	return false

func _preserve(path: String, kind: String) -> String:
	var destination := path + "." + kind + "." + str(Time.get_ticks_usec())
	var counter := 0
	while FileAccess.file_exists(destination):
		counter += 1
		destination = path + "." + kind + "." + str(Time.get_ticks_usec()) + "_" + str(counter)
	if DirAccess.rename_absolute(path, destination) != OK:
		read_only = true
		return ""
	return destination

func save() -> bool:
	if _busy:
		last_result = {"ok": false, "status": "busy"}
		return false
	if read_only or _path.is_empty():
		return _finish(false, "read_only")
	_busy = true
	var family := _family()
	if _protected_family(family):
		return false
	if family[""].status == "invalid":
		return _finish(false, "invalid_primary_requires_load")
	if not session.contracts.validate_session(session.snapshot()).is_empty():
		return _finish(false, "invalid_session")
	var payload := JSON.stringify({"version": VERSION, "state": session.snapshot()}, "", true, true)
	if payload.to_utf8_buffer().size() > MAX_BYTES:
		return _finish(false, "payload_too_large")
	if DirAccess.make_dir_recursive_absolute(_path.get_base_dir()) != OK:
		return _finish(false, "directory_write_failed")
	var preserved: Array[String] = []
	# Never silently overwrite a stale verified temp or a damaged backup.
	for suffix: String in [".tmp", ".bak"]:
		if family[suffix].status == "invalid" or (suffix == ".tmp" and family[suffix].status == "valid"):
			var kept := _preserve(_path + suffix, "corrupt" if family[suffix].status == "invalid" else "interrupted")
			if kept.is_empty():
				return _finish(false, "preservation_failed")
			preserved.append(kept)
	var temp := _path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _finish(false, "temporary_write_failed")
	file.store_string(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _read(temp).status != "valid":
		return _finish(false, "temporary_verification_failed")
	var backup := _path + ".bak"
	var moved := false
	if FileAccess.file_exists(_path):
		if _read(_path).status != "valid":
			return _finish(false, "primary_changed_during_save")
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
			return _finish(false, "backup_rotation_failed")
		if DirAccess.rename_absolute(_path, backup) != OK:
			return _finish(false, "primary_rotation_failed")
		moved = true
	if DirAccess.rename_absolute(temp, _path) != OK:
		if moved:
			DirAccess.rename_absolute(backup, _path)
		return _finish(false, "promotion_failed")
	return _finish(true, "saved", {"preserved": preserved})

func load_saved() -> bool:
	if _busy:
		last_result = {"ok": false, "status": "busy"}
		return false
	if read_only or _path.is_empty():
		return _finish(false, "read_only")
	_busy = true
	var family := _family()
	if _protected_family(family):
		return false
	var preserved: Array[String] = []
	for suffix: String in ["", ".bak", ".tmp"]:
		var item: Dictionary = family[suffix]
		if item.status == "invalid":
			var kept := _preserve(_path + suffix, "corrupt")
			if kept.is_empty():
				return _finish(false, "preservation_failed")
			preserved.append(kept)
		if item.status != "valid":
			continue
		if not suffix.is_empty():
			# Source stays available if copying is interrupted; never replaces a primary.
			if FileAccess.file_exists(_path) or DirAccess.copy_absolute(_path + suffix, _path) != OK or _read(_path).status != "valid":
				return _finish(false, "recovery_copy_failed", {"preserved": preserved})
		if not session.restore(item.state):
			return _finish(false, "restore_rejected")
		return _finish(true, "loaded" if suffix.is_empty() else "recovered", {"source": "primary" if suffix.is_empty() else suffix, "preserved": preserved})
	return _finish(false, "no_valid_save", {"preserved": preserved})
