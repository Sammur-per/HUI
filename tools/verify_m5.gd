extends SceneTree

var state: Node
var saves: Node
var third: Node
var ui: Node
var assertions := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		push_error("M5_TEST " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _fixture(guided: bool) -> void:
	saves.new_game()
	ui.sequence._finish()
	state.set_value("left_acorn_for_squirrel", guided)
	state.set_value("food_count", 5)
	state.set_value("satiety", 80)
	state.change_act(3)
	ui.scent.reset()
	current_scene.player.position = Vector2(1300, 650)
	await _frames(3)

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	saves.configure(state, "user://m5-verification/save.json")
	saves.clear_save()
	saves.new_game()
	_test_data()
	_test_hunt()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	third = current_scene.act3
	ui = current_scene.chapter
	await physics_frame
	_test_paths()
	for guided in [true, false]:
		for id in ["listen", "skip"]:
			await _fixture(guided)
			var position := Act3Data.hole_position(third._data.act, third._tuning, guided)
			_expect(third.hole.position == position, "actual variant selected on act entry")
			_expect(ui._continuation.text == "溪水的声音近了", "entry replaces placeholder")
			_expect(not third.interact() and not third.choose(id), "remote interactions refused")
			current_scene.player.position = third.hare.position + Vector2(-70, 0)
			await _frames(3)
			_expect(state.has_event("met_hare") and third.choice_panel.active, "approach discovers hare and opens choice")
			_expect(current_scene.player.is_physics_processing(), "choice keeps movement enabled")
			current_scene.player.position -= Vector2(180, 0)
			await _frames(2)
			_expect(not third.choice_panel.active and not state.get_progress(3).hare_choice_done, "unconfirmed walk-away closes without choosing")
			current_scene.player.position = third.hare.position + Vector2(-70, 0)
			await _frames(2)
			# Exercise real component signal (it closes before emitting).
			third.choice_panel._select(id)
			_expect(state.get_progress(3).hare_choice == id and state.get_progress(3).hare_choice_done, "shared component commits branch")
			_expect(state.snapshot().talked_to_hare == (id == "listen"), "talk flag follows choice")
			_expect(state.has_event("talked_to_hare") == (id == "listen"), "only listened dialogue logs its event")
			_expect(not third.choose(id) and not third._apply_choice(id), "choice locked")
			var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
			_expect(saved.version == 5 and saved.state.act_progress["3"].hare_choice == id, "choice saved immediately")
			if id == "listen":
				_expect(ui.bubble.active and ui.bubble._label.text == "吃饭的时候，也要听着天上。", "exact hare dialogue reused")
				ui.bubble.dismiss()
			current_scene.player.position = third.hole.position + Vector2(0, 40)
			await _frames(2)
			ui.scent.reset()
			_expect(ui.sniff(), "existing Space/sniff dispatch activates third-act scent")
			_expect(state.has_event("smelled_vole") and ui.scent.source_visible(third.hole.data.id), "real visible scent logs once")
			var nodes := get_node_count()
			_expect(ui.interact(), "existing interaction begins waiting")
			third._process(3.01)
			_expect(third.hunt.phase == VoleHunt.Phase.WINDOW and third.hole.head_visible and ui.interact_button.caption == "扑", "wait reveals head and pounce caption")
			_expect(third.hole._head.z_index > 0, "vole head stays above fox at the opening")
			third._process(1.21)
			_expect(third.hunt.phase == VoleHunt.Phase.IDLE and not third.hole.head_visible, "missed attempt resets without penalty")
			_expect(state.snapshot().food_count == 5 and state.snapshot().satiety == 80, "miss costs no food or satiety")
			_expect(ui.interact(), "retry after miss")
			third.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			_expect(third.hunt.phase == VoleHunt.Phase.IDLE and current_scene.player.visual.scale == Vector2.ONE, "background clears crouch")
			third.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			_expect(ui.interact(), "fresh wait after resume")
			third._process(1)
			saves.save_game()
			_expect(saves.load_game() and third.hunt.phase == VoleHunt.Phase.IDLE, "unfinished wait never resumes a timed window")
			_expect(ui.interact(), "fresh wait after load")
			third._process(3.01)
			_expect(ui.interact(), "pounce captures in live window")
			_expect(state.snapshot().food_count == 6 and state.snapshot().satiety == 96 and state.get_progress(3).vole_caught, "capture settles exactly one food and configured satiety")
			_expect(not ui.interact(), "repeat capture refused")
			_expect(not ui.scent.source_visible(third.hole.data.id) and third.hole.remaining == 0, "caught vole scent and head stay absent")
			_expect(state.get_discovered_facts() == ["hare_eyes", "fox_hearing"], "new facts follow real encounter order")
			third._process(0.4)
			_expect(state.get_act() == 4 and state.has_event("act3_done"), "capture AND choice completes act")
			var expected := ["prologue_done", "met_hare"]
			if id == "listen":
				expected.append("talked_to_hare")
			expected.append_array(["smelled_vole", "caught_vole", "act3_done"])
			_expect(state.get_event_log().map(func(e: Dictionary): return e.id) == expected, "events preserve branch order without invented skip")
			var snapshot: Dictionary = state.snapshot()
			_expect(saves.load_game() and state.snapshot() == snapshot, "completed branch round-trip exact")
			_expect(not third.choice_panel.active and third.hole.remaining == 0 and not third.hole.head_visible, "load cannot repeat choice or respawn vole")
			_expect(get_node_count() == nodes, "hunt attempts reuse nodes")
	await _test_exit_and_failure()
	await _test_input()
	await _test_capture_first()
	_test_migration()
	saves.clear_save()
	print("M5_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " timing/retry/four-branches/variants/save/migration/input/colliders")
	quit(0 if failures.is_empty() else 1)

func _test_hunt() -> void:
	var hunt := VoleHunt.new()
	hunt.configure(3, 1.2)
	_expect(not hunt.pounce(false) and not hunt.begin(true), "cannot pounce early or crouch while moving")
	_expect(hunt.begin(false), "idle begins")
	hunt.tick(2.99, false)
	_expect(hunt.phase == VoleHunt.Phase.WAITING and not hunt.pounce(false), "full wait required")
	hunt.tick(0.02, false)
	_expect(hunt.phase == VoleHunt.Phase.WINDOW and hunt.pounce(false), "window accepts pounce")
	_expect(not hunt.begin(false) and not hunt.pounce(false), "caught is terminal")
	for index in 12:
		hunt.reset(false)
		hunt.begin(false)
		hunt.tick(4.21, false)
		_expect(hunt.phase == VoleHunt.Phase.IDLE and hunt.begin(false), "oversized frame expires window and allows retry")
		hunt.tick(0.1, true)
		_expect(hunt.phase == VoleHunt.Phase.IDLE, "direction input cancels even without displacement")
	hunt.begin(false)
	hunt.tick(3, false)
	hunt.tick(1.2, false)
	_expect(not hunt.pounce(false), "window end exclusive")

func _test_data() -> void:
	var data := Act3Data.load_all()
	var tuning := WorldData.read_json("res://data/tuning.json")
	var events: Array = WorldData.read_json("res://data/events.json").events
	_expect(Act3Data.validate(data, tuning, Vector2(2560, 1440), events), "data contract valid")
	for field in ["hare_position", "hole_variants", "choices", "hunt", "text"]:
		var bad := data.duplicate(true)
		bad.act.erase(field)
		_expect(not Act3Data.validate(bad, tuning, Vector2(2560, 1440), events), "missing data refused: " + field)
	for field in ["wait_seconds", "pounce_window_seconds", "hare_alert_interval"]:
		var bad := tuning.duplicate(true)
		bad.act3[field] = -1
		_expect(not Act3Data.validate(data, bad, Vector2(2560, 1440), events), "invalid timing refused")
	var near := Act3Data.hole_position(data.act, tuning.act3, true)
	var far := Act3Data.hole_position(data.act, tuning.act3, false)
	var hare := Vector2(data.act.hare_position[0], data.act.hare_position[1])
	_expect(near.distance_to(hare) < far.distance_to(hare) and near != far, "guided hole is closer")
	_expect(tuning.act3.guided_scent_radius > tuning.act3.unguided_scent_radius and tuning.act3.guided_scent_strength > tuning.act3.unguided_scent_strength, "guided scent stronger and broader")
	for value in [{}, null, {"vole_caught": false, "hare_choice_done": false, "hare_choice": "listen", "hare_dialogue_done": false}]:
		_expect(not Act3Data.valid_progress(value), "malformed progress refused")
	var facts: Array = FactsData.load_all().facts
	_expect(facts[2].id == "hare_eyes" and facts[2].trigger_event == "met_hare" and facts[2].text == "兔子的眼睛长在头的两侧，视野非常宽，几乎能同时看到前后左右。", "hare fact exact")
	_expect(facts[3].id == "fox_hearing" and facts[3].trigger_event == "caught_vole" and facts[3].text == "狐狸的听力极好，连落叶或雪下小动物的细微动静都能听见，这帮助它捕猎。", "hearing fact exact")
	for fact in facts:
		_expect(fact.source == "待核对" and not fact.verified, "no invented source")

func _test_paths() -> void:
	var paths: Array = [third._data.act.approach_path]
	paths.append_array(third._data.act.hole_paths.values())
	for path in paths:
		var clear := true
		var distance := 0.0
		var shape := CircleShape2D.new()
		shape.radius = current_scene.tuning.player.collision_radius + 8
		while distance <= Act1Data.path_length(path):
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = shape
			query.transform.origin = Act1Data.path_point(path, distance)
			query.exclude = [current_scene.player.get_rid()]
			if not current_scene.get_world_2d().direct_space_state.intersect_shape(query).is_empty():
				clear = false
				break
			distance += 8
		_expect(clear, "route and same-bank hole clear actual colliders")

func _test_exit_and_failure() -> void:
	await _fixture(true)
	current_scene.player.position = third.hole.position
	ui.scent.reset()
	ui.sniff()
	ui.interact()
	third._process(3.01)
	var path: String = saves.save_path
	DirAccess.make_dir_absolute(path + ".tmp")
	_expect(ui.interact() and third._pending_save, "write failure holds captured result in memory")
	third._process(0.5)
	_expect(state.get_act() == 3 and state.snapshot().food_count == 6 and not ui.interact(), "failed persistence blocks completion and duplicate food")
	DirAccess.remove_absolute(path + ".tmp")
	third._process(2.1)
	_expect(not third._pending_save and state.get_act() == 3, "capture alone does not finish")
	current_scene.player.position = Vector2(1100, 800)
	third._process(1.6)
	_expect(state.get_act() == 4 and not state.has_event("met_hare") and not state.get_progress(3).hare_choice_done, "active exit after capture finishes without forged hare choice")

func _test_migration() -> void:
	var source: Dictionary = state.snapshot()
	for version in [1, 2, 3, 4]:
		var legacy := source.duplicate(true)
		legacy.act_progress.erase("3")
		if version < 4:
			legacy.erase("discovered_facts")
		if version == 1:
			legacy.erase("act_progress")
		elif version == 2:
			legacy.act_progress.erase("2")
		var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": version, "state": legacy}, "", true, true))
		file.close()
		_expect(saves.load_game(), "legacy version loads: " + str(version))
		var migrated: Dictionary = state.snapshot()
		_expect(migrated.act_progress["3"] == Act3Data.default_progress(), "old save adds only default act3 progress")
		_expect(migrated.event_log == legacy.event_log and migrated.food_count == legacy.food_count and migrated.talked_to_hare == legacy.talked_to_hare, "migration preserves old events and story values")
		_expect(migrated.discovered_facts == legacy.get("discovered_facts", []), "migration preserves discoveries without fabrication")
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
		_expect(saved.version == 5, "migration persists version five")

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _test_input() -> void:
	await _fixture(true)
	current_scene.player.position = third.hole.position + Vector2(0, 40)
	await _frames(2)
	_key(KEY_SPACE, true)
	await _frames(2)
	_key(KEY_SPACE, false)
	_expect(state.has_event("smelled_vole"), "Space reaches existing sniff handler")
	_key(KEY_E, true)
	await _frames(2)
	_key(KEY_E, false)
	_expect(third.hunt.phase == VoleHunt.Phase.WAITING, "E reaches existing interaction handler")
	_key(KEY_SHIFT, true)
	await _frames(4)
	_expect(third.hunt.phase == VoleHunt.Phase.WAITING, "sprint without direction does not cancel wait")
	_key(KEY_D, true)
	await _frames(4)
	_expect(third.hunt.phase == VoleHunt.Phase.IDLE, "effective keyboard input cancels actual crouch")
	_key(KEY_D, false)
	_key(KEY_SHIFT, false)
	await _frames(2)
	_expect(ui.interact(), "can crouch again after releasing movement")
	current_scene.player.joystick.direction = Vector2.RIGHT
	third._process(0.01)
	_expect(third.hunt.phase == VoleHunt.Phase.IDLE, "joystick direction cancels without changing joystick capture logic")
	current_scene.player.joystick.direction = Vector2.ZERO

func _test_capture_first() -> void:
	await _fixture(true)
	state.set_value("satiety", 99)
	current_scene.player.position = third.hole.position + Vector2(0, 40)
	ui.sniff()
	ui.interact()
	third._process(3.01)
	ui.interact()
	third._process(0.4)
	_expect(state.snapshot().satiety == 100 and state.get_act() == 3, "satiety clamps and capture alone stays in act")
	current_scene.player.position = third.hare.position + Vector2(-70, 0)
	await _frames(2)
	third.choice_panel._select("listen")
	third._process(0.5)
	_expect(state.get_act() == 3 and ui.bubble.active, "listen after capture waits for line to finish")
	saves.save_game()
	_expect(saves.load_game() and ui.bubble.active and not state.get_progress(3).hare_dialogue_done, "unfinished listened line resumes after load")
	ui.bubble.dismiss()
	third._process(0.1)
	_expect(state.get_act() == 4 and state.get_progress(3).hare_dialogue_done, "line completion permits end exactly once")
	var count: int = state.get_event_log().size()
	saves.load_game()
	_expect(not ui.bubble.active and state.get_event_log().size() == count, "finished line and act do not replay after load")
