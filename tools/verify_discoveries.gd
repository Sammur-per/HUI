extends SceneTree

var state: Node
var saves: Node
var note: DiscoveryNote
var assertions := 0
var failures: Array[String] = []
var signals: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		push_error("DISCOVERY_TEST " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _fact_received(id: String) -> void:
	signals.append(id)
	_expect(id in state.get_discovered_facts(), "signal observes committed discovery")
	_expect(state.get_event_log()[-1].id == state.get_fact(id).trigger_event, "signal observes successful matching event")

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	saves.configure(state, "user://discovery-verification/save.json")
	saves.clear_save()
	saves.new_game()
	_test_catalog()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	note = current_scene.discovery_note
	current_scene.chapter.sequence._finish()
	state.fact_discovered.connect(_fact_received)
	_expect(state.get_discovered_facts().is_empty() and not note.visible, "new game has no discoveries or note")
	_expect(not state.log_event("unknown", "不得发现"), "invalid event rejected")
	_expect(not state.log_event("smelled_berry", " "), "empty event rejected")
	_expect(state.get_discovered_facts().is_empty(), "rejected events cannot discover")
	_expect(state.log_event("smelled_berry", "嗅到浆果"), "first matching event recorded")
	state.change_act(2)
	_expect(state.log_event("smelled_acorn", "嗅到松果"), "second matching event in same frame")
	_expect(state.get_discovered_facts() == ["fox_scent", "squirrel_cache"], "discoveries retain encounter order")
	_expect(signals == ["fox_scent", "squirrel_cache"], "one signal per new fact")
	_expect(note.active_id == "fox_scent" and note._queue == ["squirrel_cache"], "same-frame discoveries queue without stacking")
	_expect(note._text.text == state.get_fact("fox_scent").text, "paper uses exact catalog text")
	state.log_event("smelled_berry", "再次嗅到浆果")
	note.enqueue("fox_scent")
	_expect(signals.size() == 2 and note._queue.size() == 1, "repeat events and repeated enqueue do not replay")
	var copy: Array = state.get_discovered_facts()
	copy.clear()
	var fact: Dictionary = state.get_fact("fox_scent")
	fact.text = "不得修改"
	_expect(state.get_discovered_facts().size() == 2 and state.get_fact("fox_scent").text != fact.text, "read interfaces return copies")
	_expect(not state.set_value("discovered_facts", []), "generic setter cannot invent or erase discoveries")
	_expect(note.mouse_filter == Control.MOUSE_FILTER_IGNORE and note._paper.mouse_filter == Control.MOUSE_FILTER_IGNORE and note._text.mouse_filter == Control.MOUSE_FILTER_IGNORE and note._badge.mouse_filter == Control.MOUSE_FILTER_IGNORE, "all paper controls pass through input")
	var rect := note._paper.get_global_rect()
	var joystick := current_scene.get_node("HUD/VirtualJoystick")
	var sprint := current_scene.get_node("HUD/SprintButton")
	_expect(not rect.intersects(Rect2(joystick.center - Vector2.ONE * joystick.radius, Vector2.ONE * joystick.radius * 2)), "note avoids joystick drawn circle")
	_expect(not rect.intersects(sprint.get_rect()) and not rect.intersects(current_scene.chapter.sniff_button.get_global_rect()) and not rect.intersects(current_scene.chapter.interact_button.get_global_rect()), "note avoids action buttons")
	for button in current_scene.act2.choice_panel.buttons:
		_expect(not rect.intersects(button.get_global_rect()), "note avoids choice buttons")
	current_scene.player.position = Vector2(1240, 710)
	var start: Vector2 = current_scene.player.position
	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.pressed = true
	Input.parse_input_event(key)
	var nodes := get_node_count()
	await _frames(30)
	key = InputEventKey.new()
	key.physical_keycode = KEY_D
	Input.parse_input_event(key)
	_expect(current_scene.player.position.x > start.x + 30 and current_scene.player.is_physics_processing(), "movement continues during discovery")
	_expect(current_scene.chapter.scent.activate(), "scent remains usable during discovery")
	var elapsed: float = note._elapsed
	note.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(30)
	_expect(note._elapsed == elapsed, "background freezes current card timer")
	note.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var total: float = current_scene.tuning.discovery.fade_in_seconds + current_scene.tuning.discovery.hold_seconds + current_scene.tuning.discovery.fade_out_seconds
	note._process(total)
	_expect(note.active_id == "squirrel_cache" and note._queue.is_empty(), "queue advances only after preceding fade finishes")
	_expect(note._text.text == state.get_fact("squirrel_cache").text and note._paper.modulate.a == 0, "next note starts its own fade")
	note._process(total)
	_expect(note.active_id.is_empty() and not note.visible and get_node_count() == nodes, "queue drains with one reusable paper node")
	saves.save_game()
	var before: Dictionary = state.snapshot()
	_expect(saves.load_game() and state.snapshot() == before, "version five snapshot round-trip exact")
	_expect(signals.size() == 2 and note.active_id.is_empty() and not note.visible, "load never replays discovered notes")
	state.log_event("smelled_acorn", "再次嗅到松果")
	_expect(signals.size() == 2 and not note.visible, "matching event after reload still deduplicates")
	for ids in [["unknown"], ["fox_scent", "fox_scent"], [1], "fox_scent"]:
		var bad: Dictionary = state.snapshot()
		bad.discovered_facts = ids
		_expect(not state.validate_snapshot(bad), "invalid discovery save refused")
	_test_migrations()
	saves.new_game()
	_expect(state.get_discovered_facts().is_empty() and not note.visible and note._queue.is_empty(), "new game resets state and presentation")
	saves.clear_save()
	print("DISCOVERY_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " schema/trigger/dedup/migration/queue/input")
	quit(0 if failures.is_empty() else 1)

func _test_catalog() -> void:
	var data := FactsData.load_all()
	var events: Array = WorldData.read_json("res://data/events.json").events
	_expect(FactsData.validate(data, events), "facts schema valid")
	_expect(data.facts.size() == 4 and data.facts[0].id == "fox_scent" and data.facts[1].id == "squirrel_cache", "four approved entries, first two retain order")
	_expect(data.facts[0].text == "狐狸的嗅觉非常灵敏，气味是它找食物、认路和辨认同类的重要线索。" and data.facts[1].text == "松鼠会把坚果分散埋在各处。没被找回的，有些会发芽，长成新的树。", "approved wording unchanged")
	for fact in data.facts:
		_expect(fact.source == "待核对" and fact.verified == false, "provenance remains explicitly unverified")
	for message in FactsData.warnings(data):
		print(message)
	_expect(FactsData.warnings(data).size() == 4, "unverified entries warn without blocking")
	for field in ["id", "text", "trigger_event", "source", "verified"]:
		var bad := data.duplicate(true)
		bad.facts[0].erase(field)
		_expect(not FactsData.validate(bad, events), "missing field refused: " + field)
	var bad := data.duplicate(true)
	bad.facts[1].id = "fox_scent"
	_expect(not FactsData.validate(bad, events), "duplicate fact id refused")
	bad = data.duplicate(true)
	bad.facts[0].trigger_event = "unlisted"
	_expect(not FactsData.validate(bad, events), "unlisted trigger refused")
	bad = data.duplicate(true)
	bad.facts[0].verified = "false"
	_expect(not FactsData.validate(bad, events), "verified must be bool")
	bad = data.duplicate(true)
	bad.facts[0].verified = true
	_expect(not FactsData.validate(bad, events), "placeholder cannot claim verified provenance")
	for value in [null, [], {}, {"facts": [null]}]:
		_expect(not FactsData.validate(value, events), "malformed catalog refused without crashing")

func _test_migrations() -> void:
	var source: Dictionary = state.snapshot()
	source.erase("discovered_facts")
	source.act_progress.erase("3")
	for version in [1, 2, 3]:
		var legacy := source.duplicate(true)
		if version == 1:
			legacy.erase("act_progress")
		elif version == 2:
			legacy.act_progress.erase("2")
		var file := FileAccess.open(saves.save_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": version, "state": legacy}, "", true, true))
		file.close()
		var count := signals.size()
		_expect(saves.load_game(), "legacy version loads: " + str(version))
		_expect(state.get_discovered_facts().is_empty() and signals.size() == count and not note.visible, "legacy logs never backfill discoveries")
		var migrated: Dictionary = state.snapshot()
		_expect(migrated.event_log == legacy.event_log and migrated.wish == legacy.wish and migrated.food_count == legacy.food_count, "legacy story data retained")
		if version == 3:
			migrated.erase("discovered_facts")
			migrated.act_progress.erase("3")
			_expect(migrated == legacy, "all version three fields preserved exactly")
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(saves.save_path))
		_expect(saved.version == 5, "migration persisted current version")
	_expect(state.log_event("smelled_berry", "迁移后新发生的嗅闻"), "new event after migration accepted")
	_expect(state.get_discovered_facts() == ["fox_scent"] and note.active_id == "fox_scent", "only newly occurring event creates migrated discovery")
