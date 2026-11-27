class_name StorageTx
extends RefCounted

# Two-phase helper for clearing local storage families on a real disk.
#
# A "family" is the set of files that belong to one service key, for example
# save.json, save.json.bak and save.json.tmp. Clearing two families must never
# leave one layer destroyed and the other intact, so the caller stages every
# file (reversible rename) before anything is deleted. A marker file records
# that a transaction is open: if the process dies between staging and commit,
# recover() puts the staged files back instead of silently losing them.
#
# Stage names use STAGE_SUFFIX; committed copies use the caller's suffix
# (".corrupt." or ".preserved.") and are never staged again.

const STAGE_SUFFIX := ".clearing."
const MARKER := ".hui_clear_pending"

static func marker_path(dir: String) -> String:
	return dir.path_join(MARKER)

static func family_paths(dir: String, base: String) -> PackedStringArray:
	# Every existing file that belongs to the family, staged leftovers excluded.
	var found := PackedStringArray()
	var folder := DirAccess.open(dir)
	if folder == null:
		return found
	for name in folder.get_files():
		if not (name == base or name.begins_with(base + ".")):
			continue
		if name.contains(STAGE_SUFFIX):
			continue
		found.append(dir.path_join(name))
	found.sort()
	return found

static func active_paths(paths: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for path in paths:
		if FileAccess.file_exists(path) and not String(path).contains(STAGE_SUFFIX):
			found.append(path)
	found.sort()
	return found

static func begin(dir: String, tag: String) -> bool:
	var marker := marker_path(dir)
	var file := FileAccess.open(marker, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(tag)
	file.flush()
	var error := file.get_error()
	file.close()
	return error == OK

static func end(dir: String) -> void:
	var marker := marker_path(dir)
	if FileAccess.file_exists(marker) and DirAccess.remove_absolute(marker) != OK:
		push_warning("HUI_STORAGE cannot remove clear marker; recovery will run next launch")

static func stage(records: Array, tag: String) -> Dictionary:
	# records: Array of [original_path, status]. Reversible rename only.
	var pairs: Array = []
	for record in records:
		var path: String = record[0]
		var staged := path + STAGE_SUFFIX + tag
		if DirAccess.rename_absolute(path, staged) != OK:
			return {"ok": false, "pairs": pairs, "failed": path}
		pairs.append([path, staged, record[1]])
	return {"ok": true, "pairs": pairs, "failed": ""}

static func restore(pairs: Array) -> int:
	# Undo stage() in reverse order. Returns how many files could not be restored.
	var failed := 0
	for index in range(pairs.size() - 1, -1, -1):
		var staged: String = pairs[index][1]
		var original: String = pairs[index][0]
		if not FileAccess.file_exists(staged):
			continue
		if DirAccess.rename_absolute(staged, original) != OK:
			failed += 1
	return failed

static func commit(pairs: Array, tag: String, suffixes: Dictionary = {}) -> Dictionary:
	# suffixes maps an original path to the suffix its copy must keep.
	var leftover := 0
	var kept := 0
	for pair in pairs:
		var original: String = pair[0]
		var staged: String = pair[1]
		if not FileAccess.file_exists(staged):
			continue
		var suffix: String = suffixes.get(original, "")
		if suffix.is_empty():
			if DirAccess.remove_absolute(staged) != OK:
				leftover += 1
			continue
		if DirAccess.rename_absolute(staged, original + suffix + tag) != OK:
			leftover += 1
		else:
			kept += 1
	return {"leftover": leftover, "kept": kept}

static func recover(dir: String) -> Dictionary:
	# Called at startup. With an open marker every staged file whose original is
	# missing is restored; staged files whose original still exists are duplicates.
	# Without a marker, leftovers come from a committed transaction and are junk.
	var restored := 0
	var discarded := 0
	var failed := 0
	var marker := marker_path(dir)
	var pending := FileAccess.file_exists(marker)
	var folder := DirAccess.open(dir)
	if folder == null:
		return {"restored": 0, "discarded": 0, "failed": 0, "pending": pending}
	for name in folder.get_files():
		var at := name.rfind(STAGE_SUFFIX)
		if at <= 0:
			continue
		var original := name.substr(0, at)
		var staged := dir.path_join(name)
		var target := dir.path_join(original)
		if pending and not FileAccess.file_exists(target):
			if DirAccess.rename_absolute(staged, target) == OK:
				restored += 1
			else:
				failed += 1
		elif FileAccess.file_exists(staged):
			if DirAccess.remove_absolute(staged) == OK:
				discarded += 1
			else:
				failed += 1
	if pending and failed == 0:
		end(dir)
	return {"restored": restored, "discarded": discarded, "failed": failed, "pending": pending}

static func remove_family(path: String) -> bool:
	# Immediate, non-transactional removal used by tests and by "start over".
	var folder := DirAccess.open(path.get_base_dir())
	if folder == null:
		return not DirAccess.dir_exists_absolute(path.get_base_dir())
	var base := path.get_file()
	var ok := true
	for file in folder.get_files():
		if file == base or file.begins_with(base + "."):
			if folder.remove(file) != OK:
				ok = false
	return ok
