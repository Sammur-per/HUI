extends SceneTree

const Chapter = preload("res://scripts/core/act1_data.gd")
var failures: Array[String] = []
var assertions := 0
var state: Node
var saves: Node
var chapter: Node

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
		push_error("M3_TEST " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _touch(control: Control, index: int, pressed: bool, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = point
	control._input(event)

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	saves.configure(state, "user://m3-verification/save.json")
	saves.clear_save()
	saves.new_game()
	_test_data()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	chapter = current_scene.chapter
	await physics_frame
	_test_route()
	_expect(chapter.sequence.active, "new game plays prologue")
	_expect(not current_scene.player.is_physics_processing(), "prologue owns input")
	_expect(not chapter.interact(), "early interaction refused")
	for index in 2:
		await _frames(25)
		chapter.sequence.advance()
	_expect(state.get_progress().intro_index == 2, "intro progress saved")
	_expect(saves.load_game(), "mid-prologue load")
	_expect(chapter.sequence.active and chapter.sequence.index == 2, "intro resumes current sentence")
	for index in 8:
		await _frames(25)
		chapter.sequence.advance()
	_expect(not chapter.sequence.active and current_scene.player.is_physics_processing(), "prologue restores control")
	_expect(state.snapshot().wish == "天黑之前，带一点吃的回去。\n让她看到，你已经可以了。", "wish uses both original lines")
	_expect(state.get_event_log().size() == 1 and state.get_event_log()[0].id == "prologue_done", "prologue event exactly once")
	chapter.sequence._finish()
	_expect(state.get_event_log().size() == 1, "repeated completion ignored")
	saves.load_game()
	_expect(not chapter.sequence.active, "completed prologue does not replay")
	current_scene.player.position = Vector2(360, 430)
	await _frames(3)
	_expect(chapter.bubble.active and state.has_event("met_mother"), "approach triggers real dialogue")
	saves.load_game()
	_expect(chapter.bubble.active and state.get_event_log().size() == 2, "dialogue load keeps unique meeting")
	chapter.bubble.dismiss()
	await _frames(5)
	_expect(state.has_event("mother_left") and state.get_progress().mother_route_distance > 0, "mother departure recorded after movement")
	var distance: float = state.get_progress().mother_route_distance
	saves.save_game()
	saves.load_game()
	_expect(is_equal_approx(state.get_progress().mother_route_distance, distance), "mother route resumes exact distance")
	_expect(chapter.sniff(), "scent starts")
	_expect(not chapter.sniff(), "active scent cannot stack")
	_expect(state.has_event("smelled_berry"), "visible berry scent recorded")
	_expect(chapter.scent._particles.size() == 48, "fixed particle pool")
	var count := get_node_count()
	await _frames(365)
	_expect(not chapter.scent.active and chapter.scent.cooldown > 0, "scent fades then cools down")
	_expect(not chapter.sniff(), "cooldown enforced")
	await _frames(125)
	var joystick: HuiJoystick = current_scene.get_node("HUD/VirtualJoystick")
	var sprint: SprintButton = current_scene.get_node("HUD/SprintButton")
	_touch(joystick, 0, true, joystick.center + Vector2(joystick.radius, 0))
	_touch(sprint, 1, true, sprint.center)
	_touch(chapter.sniff_button, 2, true, chapter.sniff_button.position + chapter.sniff_button.size / 2)
	_touch(chapter.sniff_button, 2, false, chapter.sniff_button.position + chapter.sniff_button.size / 2)
	_expect(chapter.scent.active and joystick.finger == 0 and sprint.finger == 1, "third-finger scent preserves joystick and sprint")
	_touch(joystick, 0, false, joystick.center)
	_expect(get_node_count() == count, "repeated scent creates no nodes")
	current_scene.player.position = chapter.berry.position
	await _frames(3)
	_expect(chapter.interact_button.visible, "nearby interaction appears")
	_expect(not chapter.sniff_button.get_global_rect().intersects(sprint.get_rect()), "sniff does not overlap sprint")
	_expect(not chapter.interact_button.get_global_rect().intersects(chapter.sniff_button.get_global_rect()), "right-thumb controls do not overlap")
	_expect(chapter.interact(), "first berry consumed")
	_expect(state.get_act() == 2 and state.snapshot().satiety == 78 and state.snapshot().food_count == 0, "first berry result and act transition")
	var expected := ["prologue_done", "met_mother", "mother_left", "smelled_berry", "ate_first_berry", "act1_done"]
	var actual: Array = state.get_event_log().map(func(event: Dictionary): return event.id)
	_expect(actual == expected, "real events in expected order")
	_expect(not chapter.interact(), "double click debounced")
	await _frames(32)
	_expect(chapter.interact(), "second berry")
	await _frames(32)
	_expect(chapter.interact(), "third berry")
	await _frames(32)
	_expect(not chapter.interact(), "depleted bush refused")
	_expect(state.snapshot().satiety == 94 and chapter.berry.remaining == 0, "finite berries and visible depletion")
	saves.load_game()
	_expect(chapter.berry.remaining == 0 and not chapter.sequence.active, "load does not refill or replay")
	_expect(state.get_event_log().filter(func(event: Dictionary): return event.id == "ate_first_berry").size() == 1, "first berry never duplicated")
	state.set_value("satiety", 99)
	state.update_progress("berries_remaining", 1)
	chapter.berry.set_remaining(1)
	await _frames(32)
	_expect(chapter.interact() and state.snapshot().satiety == 100, "satiety capped at 100")
	_test_migration()
	var controls := current_scene.get_node("HUD/DeveloperControls")
	controls._pressed()
	controls._process(2)
	controls._released()
	_expect(state.get_act() == 1 and chapter.sequence.active and state.get_event_log().is_empty(), "debug long press starts clean new game")
	chapter.sequence._finish()
	_expect(state.has_event("prologue_done") and not chapter.sequence.active, "skip writes wish and completion")
	saves.clear_save()
	print("M3_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " prologue/migration/events/interaction/scents/multitouch")
	quit(0 if failures.is_empty() else 1)

func _test_route() -> void:
	var shape := CircleShape2D.new()
	shape.radius = current_scene.tuning.player.collision_radius + 8
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.exclude = [current_scene.player.get_rid()]
	var path: Array = Chapter.load_all().scents.sources[0].path
	var length := Chapter.path_length(path)
	var clear := true
	for distance in range(0, int(ceilf(length)), 8):
		query.transform = Transform2D(0, Chapter.path_point(path, distance))
		if not current_scene.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			clear = false
			break
	_expect(clear, "authored scent route clears real forest colliders with player radius and margin")
	_expect(length >= 1900 and length <= 2300, "normal scent route takes about 15 to 18 seconds")

func _test_data() -> void:
	var data := Chapter.load_all()
	var tuning := WorldData.read_json("res://data/tuning.json")
	var map_data := WorldData.read_json("res://data/maps/autumn_forest.json")
	var events: Array = WorldData.read_json("res://data/events.json").events
	var bounds := Vector2(map_data.size[0], map_data.size[1])
	_expect(Chapter.validate(data, tuning, bounds, events), "new data schema valid")
	var bad := data.duplicate(true)
	bad.intro.lines[0].is_wish = "yes"
	_expect(not Chapter.validate(bad, tuning, bounds, events), "invalid intro marker rejected")
	bad = data.duplicate(true)
	bad.interactables.objects[0].result_event_id = "not_allowed"
	_expect(not Chapter.validate(bad, tuning, bounds, events), "invalid result reference rejected")
	bad = data.duplicate(true)
	bad.scents.sources[0].path[0] = [-1, 100]
	_expect(not Chapter.validate(bad, tuning, bounds, events), "out-of-map scent rejected")
	bad = data.duplicate(true)
	bad.act.dialogue_id = "missing"
	_expect(not Chapter.validate(bad, tuning, bounds, events), "missing dialogue rejected")
	_expect(not state.update_progress("berries_remaining", -1), "invalid progress rejected")

func _test_migration() -> void:
	var legacy: Dictionary = state.snapshot()
	legacy.erase("act_progress")
	legacy.erase("discovered_facts")
	var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "state": legacy}, "", true, true))
	file.close()
	_expect(saves.load_game(), "version 1 loads")
	var migrated: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
	_expect(migrated.version == 5 and migrated.state.act_progress["1"].berries_remaining == 3, "migration writes current version defaults")
	_expect(state.snapshot().wish == legacy.wish and state.get_event_log() == legacy.event_log, "migration preserves old fields without fake events")
