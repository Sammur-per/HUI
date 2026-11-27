extends SceneTree

const StateScript = preload("res://scripts/core/world_state.gd")
const SaveScript = preload("res://scripts/core/save_service.gd")
var failures: Array[String] = []
var assertions := 0
var folder: String
var state: Node
var saves: Node

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
		push_error("M2_TEST " + message)

func _write(text: String) -> void:
	var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
	_expect(file != null, "fixture file writable")
	if file != null:
		file.store_string(text)
		file.close()

func _run() -> void:
	folder = "user://m2-verification/" + str(Time.get_unix_time_from_system()) + "-" + str(Time.get_ticks_usec())
	state = StateScript.new()
	root.add_child(state)
	_expect(state.initialize(), "state initialized")
	saves = SaveScript.new()
	root.add_child(saves)
	saves.configure(state, folder + "/save.json")
	_test_catalog()
	_test_round_trip()
	_test_validation()
	_test_bad_saves()
	_test_transaction()
	_expect(saves.clear_save(), "clear save succeeds")
	for suffix in ["", ".bak", ".tmp"]:
		_expect(not FileAccess.file_exists(saves.save_path + suffix), "clear removes " + suffix)
	state.change_act(3)
	_expect(not FileAccess.file_exists(saves.save_path), "clear disables automatic recreation")
	_expect(not saves.load_game() and state.get_act() == 1, "load after clear starts new game")
	_cleanup()
	print("M2_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions)
	quit(0 if failures.is_empty() else 1)

func _test_catalog() -> void:
	_expect(StateScript.validate_catalog({"events": ["met_mother"]}), "valid catalog")
	for value in [{}, {"events": []}, {"events": ["same", "same"]}, {"events": [3]}, {"events": ["Not valid"]}, {"events": ["ok"], "extra": 1}]:
		_expect(not StateScript.validate_catalog(value), "invalid catalog rejected")
	print("M2_TEST PASS events.json schema cases")

func _test_round_trip() -> void:
	_expect(saves.new_game(), "new game saved")
	_expect(state.snapshot().size() == 16, "exact approved state fields")
	_expect(state.log_event("met_mother", "母狐留在窝边。"), "first event")
	_expect(state.set_value("satiety", 55.123456789012345), "high precision satiety update")
	_expect(state.set_value("alertness", 24), "integer supplied for numeric alertness")
	_expect(state.set_value("food_count", 2.0), "integral float supplied for food count")
	_expect(state.set_value("relations", {"mother": 17}), "integer supplied for numeric relation")
	for flag in StateScript.FLAGS:
		_expect(state.set_value(flag, true), "flag update")
	_expect(state.set_value("hide_duration", 2.123456789012345), "high precision duration update")
	_expect(state.update_player_position(Vector2(1200.25, 760.5)), "position update")
	_expect(state.change_act(2), "act update")
	var automatic: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
	_expect(automatic.state.act == 2 and automatic.state.time_of_day == "上午", "act auto-save")
	_expect(state.log_event("smelled_berry", "叶子之间有一缕甜味。"), "second event")
	_expect(state.log_event("ate_first_berry", "一颗浆果，\"甜\"的。\n脚步轻了一点。"), "third event")
	var before: Dictionary = state.snapshot()
	_expect(saves.save_game(), "save snapshot")
	state.reset()
	_expect(saves.load_game(), "load snapshot")
	_expect(state.snapshot() == before, "JSON round-trip exact data")
	var log: Array = state.get_event_log()
	_expect(log[0].id == "met_mother" and log[1].id == "smelled_berry" and log[2].id == "ate_first_berry", "ordered log")
	log.clear()
	before.food_count = 99
	_expect(state.get_event_log().size() == 3 and state.snapshot().food_count == 2, "snapshots do not alias state")
	_expect(not state.log_event("unlisted_event", "不得写入"), "unknown event refused")
	_expect(not state.log_event("met_mother", "   "), "empty event refused")
	_expect(state.get_event_log().size() == 3, "refused events leave log unchanged")
	_expect(state.change_act(5), "night auto-save")
	_expect(saves.load_game() and state.get_act() == 5, "night round-trip")
	print("M2_TEST PASS round-trip, ordered events, snapshots and act auto-save")

func _test_validation() -> void:
	var valid: Dictionary = state.snapshot()
	for patch in [
		{"act": 0}, {"act": 6}, {"act": 2.5}, {"act": true}, {"time_of_day": "清晨"},
		{"satiety": -1}, {"satiety": 101}, {"satiety": NAN}, {"alertness": INF},
		{"food_count": -1}, {"food_count": 1.5}, {"food_count": 2147483648},
		{"wish": ""}, {"hide_duration": -1}, {"left_acorn_for_squirrel": 1},
		{"relations": {"mother": 101}}, {"relations": {"mother": 0, "hare": 0}},
		{"player_position": {"x": -100, "y": 700}}, {"player_position": {"x": "0", "y": 700}},
		{"event_log": [{"id": "not_allowed", "act": 1, "time_of_day": "清晨", "description": "x"}]},
		{"event_log": [{"id": "met_mother", "act": 2, "time_of_day": "清晨", "description": "x"}]}
	]:
		var invalid := valid.duplicate(true)
		invalid.merge(patch, true)
		_expect(not state.validate_snapshot(invalid), "invalid state rejected " + str(patch.keys()))
	var missing := valid.duplicate(true)
	missing.erase("wish")
	_expect(not state.restore(missing), "missing field rejected")
	var extra := valid.duplicate(true)
	extra["unknown"] = true
	_expect(not state.restore(extra), "extra field rejected")
	_expect(state.snapshot() == valid, "failed restore leaves state intact")
	_expect(not state.change_act(2.5) and not state.change_act(6), "invalid act rejected")
	_expect(not state.set_value("time_of_day", "清晨"), "time cannot diverge from act")
	print("M2_TEST PASS field, range, version and consistency validation")

func _test_bad_saves() -> void:
	var valid: Dictionary = state.snapshot()
	var invalid := valid.duplicate(true)
	invalid.erase("food_count")
	for text in ["{ broken", "[]", "{}", JSON.stringify({"version": true, "state": valid}), JSON.stringify({"version": 1, "state": invalid})]:
		# Exercise corruption without a valid recovery backup.
		if FileAccess.file_exists(saves.save_path + ".bak"):
			DirAccess.remove_absolute(saves.save_path + ".bak")
		_write(text)
		_expect(not saves.load_game(), "bad save returns fallback")
		_expect(state.get_act() == 1 and state.snapshot().food_count == 0 and state.get_event_log().is_empty(), "bad save creates clean new game")
		_expect(FileAccess.file_exists(saves.save_path), "fallback saved")
	var quarantined := 0
	for name in DirAccess.get_files_at(folder):
		if ".corrupt." in name:
			quarantined += 1
	_expect(quarantined == 5, "bad originals preserved")
	print("M2_TEST PASS corrupted JSON and bad fields fall back safely; future versions covered in M6")

func _test_transaction() -> void:
	var original := FileAccess.get_file_as_string(saves.save_path)
	_expect(DirAccess.make_dir_absolute(saves.save_path + ".tmp") == OK, "simulate unwritable temp destination")
	_expect(not saves.save_game(), "failed write returns false")
	_expect(FileAccess.get_file_as_string(saves.save_path) == original, "failed write preserves primary")
	DirAccess.remove_absolute(saves.save_path + ".tmp")
	state.set_value("food_count", 4)
	_expect(saves.save_game(), "retry succeeds")
	state.set_value("food_count", 5)
	_expect(saves.save_game(), "second save succeeds")
	_expect(DirAccess.remove_absolute(saves.save_path) == OK, "simulate interrupted promotion")
	_expect(saves.load_game() and state.snapshot().food_count == 4, "missing primary recovers committed backup")
	saves.before_save.connect(_attempt_reentrant)
	_expect(saves.save_game(), "outer save survives rejected reentrancy")
	saves.before_save.disconnect(_attempt_reentrant)
	print("M2_TEST PASS failed writes preserve old save, retry, backup recovery and clear")

func _attempt_reentrant() -> void:
	_expect(not saves.save_game(), "nested save rejected")
	_expect(not saves.load_game(), "nested load rejected")
	_expect(not saves.new_game(), "nested new game rejected")
	_expect(not saves.clear_save(), "nested clear rejected")

func _cleanup() -> void:
	saves.clear_save()
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	saves.free()
	state.free()
