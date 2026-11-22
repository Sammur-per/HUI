extends SceneTree

var failures: Array[String] = []
var assertions := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
		push_error("M2_SCENE " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _run() -> void:
	var state := root.get_node("WorldState")
	var saves := root.get_node("SaveService")
	saves.configure(state, "user://m2-scene-verification/save.json")
	saves.clear_save()
	saves.new_game()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	var director := current_scene.get_node("TimeDirector")
	var controls := current_scene.get_node("HUD/DeveloperControls")
	var initial: Color = director._lighting.color
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F2
	event.pressed = true
	controls._input(event)
	_expect(state.get_act() == 2, "F2 changes act")
	await _frames(25)
	var intermediate: Color = director._lighting.color
	_expect(not intermediate.is_equal_approx(initial) and not intermediate.is_equal_approx(director._tints[1]), "tween has intermediate color")
	await _frames(100)
	_expect(director._lighting.color.is_equal_approx(director._tints[1]), "tween reaches target")
	state.change_act(4)
	await _frames(20)
	state.change_act(5)
	await _frames(110)
	_expect(director._lighting.color.is_equal_approx(director._tints[4]), "rapid changes keep latest target")
	_expect(state.get_event_log().is_empty(), "debug changes do not fabricate events")
	current_scene.player.position = Vector2(1250, 730)
	state.set_value("food_count", 7)
	state.log_event("met_mother", "场景接线测试")
	saves.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var snapshot: Dictionary = state.snapshot()
	_expect(snapshot.player_position == {"x": 1250.0, "y": 730.0}, "background save synchronizes player position")
	state.reset()
	_expect(saves.load_game(), "background snapshot loads")
	_expect(state.snapshot() == snapshot, "background round-trip retains all state")
	_expect(current_scene.player.position.is_equal_approx(Vector2(1250, 730)), "load restores player")
	_expect(director._lighting.color.is_equal_approx(director._tints[4]), "load restores lighting immediately")
	saves.clear_save()
	print("M2_SCENE ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " transition/background/player restore")
	quit(0 if failures.is_empty() else 1)
