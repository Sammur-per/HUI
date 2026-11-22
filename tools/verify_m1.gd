extends SceneTree

var failures: Array[String] = []
var world: Node2D
var fox: FoxPlayer

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error("M1_VERIFY " + message)

func _frames(count: int) -> void:
	for index in count:
		await physics_frame

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _touch(index: int, pressed: bool, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = point
	# Feed logical viewport coordinates, independent of headless window scaling.
	world.get_node("HUD/VirtualJoystick")._input(event)
	world.get_node("HUD/SprintButton")._input(event)

func _move(start: Vector2, keys: Array, count := 60) -> Vector2:
	fox.position = start
	await _frames(2)
	for code in keys:
		_key(code, true)
	await _frames(count)
	for code in keys:
		_key(code, false)
	await _frames(2)
	return fox.position

func _run() -> void:
	var saves := root.get_node("SaveService")
	saves.configure(root.get_node("WorldState"), "user://m1-verification/save.json")
	saves.clear_save()
	saves.new_game()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await _frames(3)
	world = current_scene
	world.chapter.sequence._finish()
	fox = world.player
	var start := Vector2(1240, 710)
	var straight := await _move(start, [KEY_D])
	var diagonal := await _move(start, [KEY_D, KEY_W])
	_expect(absf(straight.distance_to(start) - world.tuning.player.move_speed) < 5, "WASD speed")
	_expect(absf(diagonal.distance_to(start) - straight.distance_to(start)) < 5, "Diagonal normalization")
	var stopped := fox.position
	await _frames(20)
	_expect(fox.position.distance_to(stopped) < 0.01, "Release stops motion")
	for key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await _move(start, [key], 5)
		var expected: Vector2 = {KEY_W: Vector2.UP, KEY_A: Vector2.LEFT, KEY_S: Vector2.DOWN, KEY_D: Vector2.RIGHT}[key]
		_expect(fox.facing == expected, "Four-way facing")
	var sprint_straight := await _move(start, [KEY_D, KEY_SHIFT])
	await _frames(12)
	_expect(absf(fox.current_speed - fox.move_speed) < 0.1, "Shift release restores base speed")
	var sprint_diagonal := await _move(start, [KEY_D, KEY_W, KEY_SHIFT])
	_expect(sprint_straight.distance_to(start) > straight.distance_to(start) * 1.5, "Shift increases speed")
	_expect(absf(sprint_diagonal.distance_to(start) - sprint_straight.distance_to(start)) < 5, "Sprint diagonal normalization")
	await _frames(12)
	for kind in ["tree", "rock", "water"]:
		var obstacle: Dictionary
		for item in world.map_data.obstacles:
			if item.type == kind:
				obstacle = item
				break
		var center := Vector2(obstacle.position[0], obstacle.position[1])
		var radius: float = obstacle.radius * (0.3 if kind == "tree" else 0.82)
		if kind == "water":
			radius = obstacle.radius
		var final := await _move(center - Vector2(radius + 60, 0), [KEY_D], 90)
		_expect(final.x < center.x - radius + 1, kind + " blocks player")
		final = await _move(center - Vector2(radius + 90, 0), [KEY_D, KEY_SHIFT], 90)
		_expect(final.x < center.x - radius + 1, kind + " blocks maximum sprint speed")
		await _frames(12)
		if kind != "water":
			var glance_start := center - Vector2(radius + 35, 20)
			var glance_end := await _move(glance_start, [KEY_D, KEY_S])
			_expect(glance_end.distance_to(glance_start) > 35, kind + " allows sliding")
	var edges := [
		[Vector2(70, 720), [KEY_A]], [Vector2(2490, 720), [KEY_D]],
		[Vector2(1280, 70), [KEY_W]], [Vector2(1280, 1370), [KEY_S]]
	]
	var camera: Camera2D = fox.get_node("Camera2D")
	for edge in edges:
		var final := await _move(edge[0], edge[1], 90)
		_expect(final.x >= 36 and final.x <= 2524 and final.y >= 36 and final.y <= 1404, "World boundary")
		await _frames(90)
		var view_center := camera.get_screen_center_position()
		var half := root.get_visible_rect().size / camera.zoom / 2
		_expect(view_center.x - half.x >= -1 and view_center.y - half.y >= -1 and view_center.x + half.x <= 2561 and view_center.y + half.y <= 1441, "Camera exposes no blank space")
	fox.position = start
	var joystick: HuiJoystick = world.get_node("HUD/VirtualJoystick")
	_touch(0, true, joystick.center + Vector2(joystick.radius, 0))
	await _frames(2)
	_expect(joystick.direction.x > 0.99, "Touch captures joystick")
	_touch(1, true, joystick.center - Vector2(joystick.radius, 0))
	_touch(1, false, joystick.center)
	_expect(joystick.direction.x > 0.99, "Second finger does not steal joystick")
	var sprint: SprintButton = world.get_node("HUD/SprintButton")
	_touch(1, true, sprint.center)
	await _frames(12)
	_expect(joystick.finger == 0 and sprint.finger == 1 and fox.sprint_requested, "Independent dual touch sprint")
	_expect(absf(fox.current_speed - fox.move_speed * fox.sprint_multiplier) < 0.1, "Sprint reaches configured maximum")
	_touch(1, false, sprint.center)
	await _frames(12)
	_expect(not sprint.held and joystick.finger == 0 and absf(fox.current_speed - fox.move_speed) < 0.1, "Sprint release preserves joystick")
	await _frames(30)
	_expect(fox.position.x > start.x + 40, "Touch moves fox")
	_touch(0, false, joystick.center)
	_expect(joystick.direction == Vector2.ZERO, "Touch release clears input")
	stopped = fox.position
	await _frames(15)
	_expect(fox.position.distance_to(stopped) < 0.01, "Touch release stops motion")
	_touch(0, true, joystick.center + Vector2(1, 0))
	_expect(joystick.direction == Vector2.ZERO, "Joystick deadzone")
	_touch(1, true, sprint.center)
	joystick.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_expect(joystick.finger == -1 and joystick.direction == Vector2.ZERO and not sprint.held and not fox.sprint_requested, "Focus loss resets both inputs")
	_touch(0, true, joystick.center + Vector2(joystick.radius, 0))
	_touch(1, true, sprint.center)
	_touch(0, false, joystick.center)
	_expect(not sprint.held and sprint.finger == -1, "Joystick interruption clears sprint")
	print("M1_VERIFY ", "PASS movement/collision/camera/dual-touch/sprint" if failures.is_empty() else "FAIL " + str(failures))
	saves.clear_save()
	quit(0 if failures.is_empty() else 1)
