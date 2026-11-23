extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	if change_scene_to_file("res://scenes/agent_smoke.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await _frames(3)
	var scene = current_scene
	var player = scene.get_node("player")
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _frames(2)
	assert(not scene.collected, "Interaction must require proximity")
	_key(KEY_D, true)
	await _frames(100)
	_key(KEY_D, false)
	await _frames(2)
	assert(player.position.x > 780, "Movement must advance player")
	assert(scene.prompt.visible, "Nearby interaction prompt must appear")
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _frames(2)
	assert(scene.collected and scene.interaction_count == 1, "Collect exactly once")
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _frames(2)
	assert(scene.interaction_count == 1, "Repeated input must not duplicate collection")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://build/agent-smoke.png") == OK)
	player.position = Vector2(640, 480)
	_key(KEY_S, true)
	await _frames(50)
	_key(KEY_S, false)
	await _frames(2)
	assert(player.position.y < 520, "Stone must stop player")
	player.position = Vector2(1150, 420)
	_key(KEY_D, true)
	await _frames(60)
	_key(KEY_D, false)
	await _frames(2)
	assert(player.position.x < 1190, "Boundary must stop player")
	print("HUI_AGENT_SMOKE PASS movement/proximity/prompt/interaction/idempotence/stone/boundary")
	quit()
