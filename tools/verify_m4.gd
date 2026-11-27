extends SceneTree

var state: Node
var saves: Node
var ui: Node
var second: Node
var assertions := 0
var failures: Array[String] = []
var legacy: Dictionary

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		push_error("M4_TEST " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _write(version: int, snapshot: Dictionary) -> void:
	var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": version, "state": snapshot}, "", true, true))
	file.close()

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	saves.configure(state, "user://m4-verification/save.json")
	saves.clear_save()
	saves.new_game()
	_test_data()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	ui = current_scene.chapter
	second = current_scene.act2
	await physics_frame
	_test_route()
	for id in ["take", "leave"]:
		await _first_act()
		if id == "take":
			legacy = state.snapshot()
			legacy.act_progress.erase("2")
			legacy.act_progress.erase("3")
			legacy.erase("discovered_facts")
		_expect(ui._continuation.text == second._data.act.text.entry_hint, "act two replaces placeholder")
		_expect(not second.open_choice(), "remote and unsmelled choice refused")
		_expect(not second.sniff(), "act change preserves active scent timing")
		await _frames(485)
		_expect(second.sniff(), "far sniff permitted without discovery")
		_expect(not state.has_event("smelled_acorn"), "distant sniff cannot fabricate discovery")
		await _frames(485)
		current_scene.player.position = second.acorn.position + Vector2(0, 70)
		await _frames(4)
		_expect(ui.bubble.active and state.has_event("met_squirrel"), "actual approach triggers mutter")
		_expect(saves.load_game(), "unfinished mutter loads")
		_expect(ui.bubble.active and state.get_event_log().filter(func(event: Dictionary): return event.id == "met_squirrel").size() == 1, "mutter resumes without duplicate meeting")
		ui.bubble.dismiss()
		_expect(state.get_progress(2).dialogue_done, "dialogue completion checkpoint")
		_expect(second.sniff(), "nearby sniff starts")
		_expect(state.has_event("smelled_acorn") and ui.scent.source_visible(second.acorn.data.id), "real golden scent discovery")
		state.set_value("food_count", 5)
		var satiety: float = state.snapshot().satiety
		var joystick := current_scene.get_node("HUD/VirtualJoystick")
		var sprint := current_scene.get_node("HUD/SprintButton")
		_touch(joystick, 0, true, joystick.center)
		_touch(sprint, 1, true, sprint.center)
		_expect(ui.interact() and second.choice_panel.active, "acorn interaction opens reusable choice")
		_expect(joystick.finger == -1 and not sprint.held and not current_scene.player.is_physics_processing(), "choice suspends only movement and clears held inputs")
		var position: Vector2 = current_scene.player.position
		var elapsed: float = second.squirrel._elapsed
		await _frames(30)
		_expect(current_scene.player.position == position and second.squirrel._elapsed > elapsed and ui.scent.active, "world and scent continue while movement is suspended")
		var a: Rect2 = second.choice_panel.buttons[0].get_global_rect()
		var b: Rect2 = second.choice_panel.buttons[1].get_global_rect()
		_expect(not a.intersects(b) and not a.intersects(ui.sniff_button.get_global_rect()) and not b.intersects(ui.sniff_button.get_global_rect()), "choice controls do not overlap")
		_expect(not a.intersects(sprint.get_rect()) and not b.intersects(sprint.get_rect()), "choice avoids sprint")
		_expect(not second.choose("invalid"), "unknown choice id refused")
		saves.save_game()
		_expect(saves.load_game() and not state.get_progress(2).choice_done and second.acorn.remaining == 1 and not second.choice_panel.active, "unconfirmed choice load preserves acorn and no result")
		_expect(second.open_choice(), "unconfirmed choice can reopen")
		var button: TouchAction = second.choice_panel.buttons[0 if id == "take" else 1]
		_touch(button, 2, true, button.position + button.size / 2)
		button.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_expect(button.finger == -1 and not state.get_progress(2).choice_done, "focus loss clears option press without choosing")
		_touch(button, 2, false, button.position + button.size / 2)
		_expect(not state.get_progress(2).choice_done, "stale release cannot choose")
		_touch(button, 2, true, button.position + button.size / 2)
		_touch(button, 2, false, button.position + button.size / 2)
		_expect(state.get_progress(2).choice == id and not second.choice_panel.active, "real option signal applies branch")
		_expect(state.snapshot().food_count == (6 if id == "take" else 5) and state.snapshot().left_acorn_for_squirrel == (id == "leave"), "branch item delta and flag")
		_expect(state.snapshot().satiety == satiety and state.snapshot().alertness == 10, "choice does not change unrelated resources")
		_expect(second.acorn.remaining == 0 and not state.get_progress(2).acorn_present and not ui.scent.source_visible(second.acorn.data.id), "both branches remove visible cone and scent")
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
		_expect(saved.version == 5 and saved.state.act == 2 and saved.state.act_progress["2"].choice == id, "branch immediately saved before presentation completes")
		_expect(current_scene.player.is_physics_processing(), "choice restores movement")
		_expect(not second.choose(id) and not second.open_choice(), "confirmed choice cannot repeat")
		_expect(saves.load_game() and second._reacting and second.acorn.remaining == 0, "pending branch presentation resumes without refill")
		_expect(state.snapshot().food_count == (6 if id == "take" else 5), "resume never applies item delta twice")
		if id == "leave":
			_expect(ui.bubble.active and ui.bubble._hold_seconds == 8 and ui.bubble._panel.size.y > 82, "thanks uses same wrapped bubble and readable hold")
			var before: float = ui.bubble._elapsed
			ui.bubble.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			second.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			await _frames(120)
			_expect(ui.bubble._elapsed == before and state.get_act() == 2, "background pauses result presentation")
			ui.bubble.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			second.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			ui.bubble.dismiss()
		else:
			_expect(not ui.bubble.active and second.squirrel.mode == "smooth_soil", "take is silent smoothing action")
			await _frames(185)
		_expect(state.get_act() == 3 and state.has_event("act2_done"), "presentation finishes into noon")
		var expected := ["prologue_done", "met_mother", "mother_left", "smelled_berry", "ate_first_berry", "act1_done", "met_squirrel", "smelled_acorn", "took_acorn" if id == "take" else "left_acorn", "act2_done"]
		var actual: Array = state.get_event_log().map(func(event: Dictionary): return event.id)
		_expect(actual == expected, "ordered real events for " + id)
		var complete: Dictionary = state.snapshot()
		_expect(saves.load_game() and state.snapshot() == complete and second.acorn.remaining == 0, "completed branch round-trip exact")
		_expect(not second.open_choice() and not ui.sequence.active, "completed load cannot choose or replay prologue")
		_expect(ui._continuation.text == current_scene.act3._data.act.text.entry_hint, "third act creek hint")
	_test_migration()
	await _test_write_failure()
	saves.clear_save()
	print("M4_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " branches/migration/resume/choice-input/colliders")
	quit(0 if failures.is_empty() else 1)

func _first_act() -> void:
	saves.new_game()
	await _frames(3)
	ui.sequence._finish()
	current_scene.player.position = Vector2(360, 430)
	await _frames(4)
	ui.bubble.dismiss()
	await _frames(5)
	ui.sniff()
	current_scene.player.position = ui.berry.position
	await _frames(3)
	_expect(ui.interact() and state.get_act() == 2, "first act flows directly into second")
	await _frames(3)

func _touch(control: Control, finger: int, pressed: bool, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = pressed
	event.position = point
	control._input(event)

func _test_data() -> void:
	var data := Act2Data.load_all()
	var tuning := WorldData.read_json("res://data/tuning.json")
	var map_data := WorldData.read_json("res://data/maps/autumn_forest.json")
	var events: Array = WorldData.read_json("res://data/events.json").events
	var bounds := Vector2(map_data.size[0], map_data.size[1])
	_expect(Act2Data.validate(data, tuning, bounds, events), "act two data schema valid")
	for field in ["food_count_delta", "event_id", "reaction", "left_acorn_for_squirrel"]:
		var bad := data.duplicate(true)
		bad.act.choices[0][field] = "invalid"
		_expect(not Act2Data.validate(bad, tuning, bounds, events), "bad choice field refused: " + field)
	var bad := data.duplicate(true)
	bad.act.choices[1].id = "take"
	_expect(not Act2Data.validate(bad, tuning, bounds, events), "duplicate choice refused")
	bad = data.duplicate(true)
	bad.act.dialogue_id = "missing"
	_expect(not Act2Data.validate(bad, tuning, bounds, events), "missing dialogue refused")
	bad = data.duplicate(true)
	bad.interactables.objects[1].quantity = 2
	_expect(not Act2Data.validate(bad, tuning, bounds, events), "acorn quantity must be one")
	bad = data.duplicate(true)
	bad.scents.sources[2].acts = [true]
	_expect(not Act2Data.validate(bad, tuning, bounds, events), "invalid scent act refused")
	bad = data.duplicate(true)
	bad.scents.sources[2].path[0] = [10, 10]
	_expect(not Act2Data.validate(bad, tuning, bounds, events), "scent origin must match actual cone")
	for progress in [{}, {"dialogue_done":false,"choice_done":true,"choice":"take","acorn_present":true}, {"dialogue_done":true,"choice_done":false,"choice":"leave","acorn_present":true}]:
		_expect(not Act2Data.valid_progress(progress), "inconsistent progress refused")

func _test_route() -> void:
	var shape := CircleShape2D.new()
	shape.radius = current_scene.tuning.player.collision_radius + 8
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.exclude = [current_scene.player.get_rid()]
	var path: Array = Act2Data.load_all().act.approach_path
	var length := Act1Data.path_length(path)
	var clear := true
	for distance in range(0, int(ceilf(length)), 8):
		query.transform = Transform2D(0, Act1Data.path_point(path, distance))
		if not current_scene.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			clear = false
			break
	_expect(clear and length / current_scene.tuning.player.move_speed >= 15 and length / current_scene.tuning.player.move_speed <= 25, "approach route clears actual colliders and meets travel target")

func _test_migration() -> void:
	_write(2, legacy)
	_expect(saves.load_game(), "version two migration loads")
	var migrated: Dictionary = state.snapshot()
	var progress: Dictionary = migrated.act_progress["2"]
	_expect(progress == Act2Data.default_progress(), "version two defaults no chosen cone")
	migrated.act_progress.erase("2")
	migrated.act_progress.erase("3")
	migrated.erase("discovered_facts")
	_expect(migrated == legacy, "migration preserves all old fields and event order")
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
	_expect(file.version == 5, "migration persists current version")
	var invalid := legacy.duplicate(true)
	invalid.act_progress["unexpected"] = {}
	# Test invalid migration without a valid backup masking the failure.
	if FileAccess.file_exists(saves.save_path + ".bak"):
		DirAccess.remove_absolute(saves.save_path + ".bak")
	_write(2, invalid)
	_expect(not saves.load_game() and state.get_act() == 1, "invalid version two falls back safely")

func _test_write_failure() -> void:
	await _first_act()
	current_scene.player.position = second.acorn.position
	await _frames(3)
	ui.bubble.dismiss()
	ui.scent.reset()
	second.sniff()
	_expect(second.open_choice(), "write-failure fixture opens choice")
	var path: String = saves.save_path
	DirAccess.make_dir_absolute(path + ".tmp")
	_expect(second.choose("take") and second._pending_save, "failed write retains one pending settlement")
	_expect(not second.choose("take") and state.snapshot().food_count == 1, "write retry cannot duplicate food")
	await _frames(190)
	_expect(state.get_act() == 2 and not state.has_event("act2_done"), "failed persistence cannot advance act")
	DirAccess.remove_absolute(path + ".tmp")
	await _frames(310)
	_expect(state.get_act() == 3 and state.snapshot().food_count == 1, "successful retry completes exactly once")
