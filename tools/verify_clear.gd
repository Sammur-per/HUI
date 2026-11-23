extends SceneTree

# Real-disk verification for the transactional "clear all local data" operation.
# Failures are injected with the operating system itself: an open file handle
# blocks rename and delete on Windows, so staging fails exactly like a locked or
# broken storage would. No filesystem is mocked.

const ProfileScript = preload("res://scripts/core/profile_service.gd")
const Tx = preload("res://scripts/core/storage_tx.gd")

var state: Node
var saves: Node
var profile: Node
var folder := "user://clear-verification/"
var journey := folder + "save.json"
var profile_path := folder + "profile.json"
var assertions := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		push_error("CLEAR_TEST " + message)

func _write(path: String, value: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "fixture writable: " + path)
	if file != null:
		file.store_string(JSON.stringify(value, "", true, true))
		file.close()

func _names() -> PackedStringArray:
	DirAccess.make_dir_recursive_absolute(folder)
	return DirAccess.get_files_at(folder)

func _purge() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + name)

func _staged() -> Array[String]:
	var found: Array[String] = []
	for name in _names():
		if name.contains(Tx.STAGE_SUFFIX):
			found.append(name)
	return found

func _preserved() -> Array[String]:
	var found: Array[String] = []
	var base: String = journey.get_file() + ".bak.preserved."
	for name in _names():
		if name.begins_with(base):
			found.append(name)
	return found

func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)

func _seed() -> void:
	_purge()
	saves.configure(state, journey)
	profile.configure(state, profile_path)
	state.reset()
	_expect(saves.new_game(), "fixture journey created")
	state.change_act(2)
	_expect(saves.save_game(), "fixture journey saved with a previous generation")
	_expect(FileAccess.file_exists(journey) and FileAccess.file_exists(journey + ".bak"), "fixture has primary and backup")
	profile.load_profile()
	_expect(profile.set_identity("旅人甲", "leaf"), "fixture identity saved")
	profile.add_play_seconds(120.0)
	_expect(profile.journey_started(), "fixture counter saved")
	_expect(profile.save_profile(), "fixture profile saved")

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	profile = root.get_node("ProfileService")
	DirAccess.make_dir_recursive_absolute(folder)
	_test_normal_clear()
	_test_journey_layer_failure()
	_test_profile_layer_failure()
	_test_midway_rollback()
	_test_future_blocks_clear()
	_test_corrupt_quarantine_protection()
	_test_interrupted_transaction_recovers()
	_test_restart_after_clear()
	_test_guard_paths()
	_purge()
	print("CLEAR_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " normal/failure/rollback/future/quarantine/crash/restart")
	quit(0 if failures.is_empty() else 1)

func _test_normal_clear() -> void:
	_seed()
	# save_game() rotation during seeding already keeps one generation on disk.
	var seed_kept := {}
	for name in _preserved():
		seed_kept[name] = true
	var backup_bytes := _bytes(journey + ".bak")
	var result: Dictionary = profile.clear_all(journey)
	_expect(result.ok and result.status == "ok", "normal clear reports ok")
	_expect(not FileAccess.file_exists(journey), "journey primary removed")
	_expect(not FileAccess.file_exists(journey + ".bak"), "journey backup name released")
	_expect(not FileAccess.file_exists(journey + ".tmp"), "journey temp removed")
	var kept := _preserved()
	var added: Array[String] = []
	for name in kept:
		if not seed_kept.has(name):
			added.append(name)
	_expect(added.size() == 1, "clear keeps exactly one new .preserved generation")
	_expect(added.size() == 1 and _bytes(folder + added[0]) == backup_bytes, "preserved copy is byte exact")
	_expect(FileAccess.file_exists(profile_path) and not FileAccess.file_exists(profile_path + ".bak"), "profile replaced by a fresh file only")
	var fresh: Dictionary = profile.read_file(profile_path)
	_expect(fresh.ok and fresh.data.nickname == "旅人" and fresh.data.collected_facts.is_empty(), "fresh profile is default")
	_expect(fresh.ok and int(fresh.data.stats.journeys_started) == 0, "fresh profile counters reset")
	_expect(_staged().is_empty(), "no staged files left after commit")
	_expect(not FileAccess.file_exists(Tx.marker_path(folder)), "clear marker removed after commit")
	print("CLEAR_STEP normal clear ok=true status=", result.status, " kept=", kept.size())

func _test_journey_layer_failure() -> void:
	_seed()
	var journey_bytes := _bytes(journey)
	var profile_bytes := _bytes(profile_path)
	var handle := FileAccess.open(journey, FileAccess.READ)
	_expect(handle != null, "journey lock handle opened")
	var result: Dictionary = profile.clear_all(journey)
	_expect(not result.ok, "blocked journey layer refuses the whole clear")
	_expect(result.status == "stage_failed", "journey layer failure reports stage_failed")
	_expect(FileAccess.file_exists(journey) and _bytes(journey) == journey_bytes, "journey bytes unchanged after failure")
	_expect(_bytes(profile_path) == profile_bytes, "profile untouched when the journey cannot be staged")
	_expect(_staged().is_empty(), "no staged files after journey-layer failure")
	_expect(not FileAccess.file_exists(Tx.marker_path(folder)), "marker cleared after journey-layer failure")
	if handle != null:
		handle.close()
	print("CLEAR_STEP journey failure status=", result.status)

func _test_profile_layer_failure() -> void:
	_seed()
	var journey_bytes := _bytes(journey)
	var profile_bytes := _bytes(profile_path)
	var handle := FileAccess.open(profile_path, FileAccess.READ)
	_expect(handle != null, "profile lock handle opened")
	var result: Dictionary = profile.clear_all(journey)
	_expect(not result.ok, "blocked profile layer refuses the whole clear")
	_expect(result.status == "stage_failed", "profile layer failure reports stage_failed after rollback")
	_expect(int(result.restore_failed) == 0, "rollback restored every staged file")
	_expect(FileAccess.file_exists(journey) and _bytes(journey) == journey_bytes, "journey restored byte exact")
	_expect(_bytes(profile_path) == profile_bytes, "profile unchanged")
	_expect(_staged().is_empty(), "no staged files after rollback")
	if handle != null:
		handle.close()
	print("CLEAR_STEP profile failure status=", result.status)

func _test_midway_rollback() -> void:
	_seed()
	_write(journey + ".tmp", {"version": 5, "state": state.snapshot()})
	_write(journey + ".corrupt.1111", {"quarantined": true})
	var snapshot := {}
	for path in [journey, journey + ".bak", journey + ".tmp"]:
		snapshot[path] = _bytes(path)
	var quarantine_bytes := _bytes(journey + ".corrupt.1111")
	var handle := FileAccess.open(profile_path, FileAccess.READ)
	var result: Dictionary = profile.clear_all(journey)
	_expect(not result.ok and int(result.restore_failed) == 0, "midway failure rolls back without restore errors")
	for path in snapshot:
		_expect(FileAccess.file_exists(path) and _bytes(path) == snapshot[path], "restored byte exact: " + path.get_file())
	_expect(_bytes(journey + ".corrupt.1111") == quarantine_bytes, "quarantine copy never touched by a failed clear")
	_expect(_staged().is_empty(), "no staged leftovers after midway rollback")
	if handle != null:
		handle.close()
	print("CLEAR_STEP midway rollback status=", result.status, " restore_failed=", result.restore_failed)

func _test_future_blocks_clear() -> void:
	_seed()
	var journey_bytes := _bytes(journey)
	_write(profile_path, {"version": 2, "nickname": "新版本"})
	var profile_bytes := _bytes(profile_path)
	var result: Dictionary = profile.clear_all(journey)
	_expect(not result.ok and result.status == "future", "future profile blocks clear-all")
	_expect(FileAccess.file_exists(journey) and _bytes(journey) == journey_bytes, "journey untouched when profile is future")
	_expect(_bytes(profile_path) == profile_bytes, "future profile itself preserved")
	_seed()
	_write(journey, {"version": 6, "state": {"new_schema": true}})
	var future_journey := _bytes(journey)
	var profile_now := _bytes(profile_path)
	var second: Dictionary = profile.clear_all(journey)
	_expect(not second.ok and second.status == "future", "future journey blocks clear-all")
	_expect(_bytes(journey) == future_journey, "future journey preserved")
	_expect(_bytes(profile_path) == profile_now, "profile preserved when journey is future")
	_expect(_staged().is_empty(), "no staged files when future data blocks the clear")
	print("CLEAR_STEP future blocked status=", second.status)

func _test_corrupt_quarantine_protection() -> void:
	_seed()
	_write(journey + ".corrupt.2222", {"raw": "damaged"})
	_write(profile_path + ".corrupt.3333", {"raw": "damaged"})
	var quarantine := _bytes(journey + ".corrupt.2222")
	var handle := FileAccess.open(profile_path, FileAccess.READ)
	var failed: Dictionary = profile.clear_all(journey)
	_expect(not failed.ok, "clear refuses while a layer is blocked")
	_expect(FileAccess.file_exists(journey + ".corrupt.2222") and _bytes(journey + ".corrupt.2222") == quarantine, "journey quarantine kept byte exact on failure")
	_expect(FileAccess.file_exists(profile_path + ".corrupt.3333"), "profile quarantine kept on failure")
	if handle != null:
		handle.close()
	var result: Dictionary = profile.clear_all(journey)
	_expect(result.ok, "clear succeeds after the lock is released")
	_expect(FileAccess.file_exists(journey + ".corrupt.2222"), "journey quarantine copy kept by contract after clear")
	_expect(not FileAccess.file_exists(profile_path + ".corrupt.3333"), "profile family including quarantine removed")
	print("CLEAR_STEP quarantine failed_status=", failed.status, " then_ok=", result.ok)

func _test_interrupted_transaction_recovers() -> void:
	_seed()
	var journey_bytes := _bytes(journey)
	var profile_bytes := _bytes(profile_path)
	_expect(Tx.begin(folder, "crashtest"), "transaction marker written")
	_expect(DirAccess.rename_absolute(journey, journey + Tx.STAGE_SUFFIX + "crashtest") == OK, "journey staged like an interrupted clear")
	_expect(DirAccess.rename_absolute(profile_path, profile_path + Tx.STAGE_SUFFIX + "crashtest") == OK, "profile staged like an interrupted clear")
	_expect(not FileAccess.file_exists(journey) and not FileAccess.file_exists(profile_path), "interrupted clear leaves no active file")
	var recovered := Tx.recover(folder)
	_expect(int(recovered.restored) == 2 and int(recovered.failed) == 0, "startup recovery restores both staged layers")
	_expect(FileAccess.file_exists(journey) and _bytes(journey) == journey_bytes, "journey bytes restored after interrupted clear")
	_expect(FileAccess.file_exists(profile_path) and _bytes(profile_path) == profile_bytes, "profile bytes restored after interrupted clear")
	_expect(not FileAccess.file_exists(Tx.marker_path(folder)), "marker removed once recovery succeeds")
	_write(journey + Tx.STAGE_SUFFIX + "committed", {"junk": true})
	var discarded := Tx.recover(folder)
	_expect(int(discarded.discarded) == 1, "leftover from a committed clear is discarded, not restored")
	_expect(not FileAccess.file_exists(journey + Tx.STAGE_SUFFIX + "committed"), "committed leftover removed")
	print("CLEAR_STEP recovery restored=", recovered.restored, " discarded=", discarded.discarded)

func _test_restart_after_clear() -> void:
	_seed()
	_expect(saves.peek_save().ok, "journey exists before clearing")
	var result: Dictionary = profile.clear_all(journey)
	_expect(result.ok, "clear succeeds before restart check")
	var restarted = ProfileScript.new()
	restarted.configure(state, profile_path)
	_expect(restarted.load_profile(), "restarted profile loads")
	_expect(restarted.data.nickname == "旅人" and restarted.data.collected_facts.is_empty(), "restarted profile is default")
	_expect(int(restarted.data.stats.journeys_started) == 0 and float(restarted.data.stats.total_play_seconds) == 0.0, "restarted counters are zero")
	_expect(restarted.data.avatar_id == "paw" and not restarted.read_only, "restarted profile is writable with the default avatar")
	restarted.free()
	saves.configure(state, journey)
	_expect(saves.peek_save().status == "missing", "restarted journey is absent")
	_expect(not saves.read_only, "journey service is writable after restart")
	print("CLEAR_STEP restart defaults ok=", result.ok)

func _test_guard_paths() -> void:
	_seed()
	var other: Dictionary = profile.clear_all(folder + "other.json")
	_expect(not other.ok and other.status == "path_mismatch", "mismatched journey path refused")
	_expect(FileAccess.file_exists(journey) and FileAccess.file_exists(profile_path), "guard refusal deletes nothing")
	print("CLEAR_STEP guard status=", other.status)
