extends Node2D

const Data = preload("res://scripts/core/world_data.gd")
const Chapter = preload("res://scripts/core/act1_director.gd")
const SecondChapter = preload("res://scripts/core/act2_director.gd")
var tuning: Dictionary
var map_data: Dictionary
var map_size := Vector2.ZERO
var player: FoxPlayer
var sample_elapsed := 0.0
var sample_frames: Array[float] = []
var sample_distance := 0.0
var previous_position := Vector2.ZERO
var collision_frames := 0
var last_sample_tick := 0
var sprint_frames := 0
var scent_frames := 0
var visible_scent_frames := 0
var choice_frames := 0
var chapter: Node
var act2: Node
var act3: Node
# Shared presentation remains one instance across acts; chapter aliases preserve
# the first-act callers while the scene owns the references.
var scent_view: ScentView
var dialogue_bubble: DialogueBubble
var text_sequence: TextSequence
var discovery_note: DiscoveryNote

func _ready() -> void:
	tuning = Data.read_json("res://data/tuning.json")
	map_data = Data.read_json("res://data/maps/autumn_forest.json")
	if not Data.validate_tuning(tuning) or not Data.validate_map(map_data):
		push_error("Invalid forest map or tuning. Check docs/design.md data contract.")
		get_tree().quit(1)
		return
	Engine.max_fps = int(tuning.performance.target_fps)
	map_size = Vector2(map_data.size[0], map_data.size[1])
	var ground: ForestVisual = $Ground
	ground.map_size = map_size
	ground.seed_value = int(map_data.decoration_seed)
	ground.queue_redraw()
	for item in map_data.obstacles:
		_add_obstacle(item)
	_add_boundaries()
	_configure_keyboard()
	player = $Actors/Player
	player.configure(tuning)
	player.position = Vector2(map_data.spawn[0], map_data.spawn[1])
	previous_position = player.position
	var joystick: HuiJoystick = $HUD/VirtualJoystick
	joystick.configure(tuning.joystick)
	player.joystick = joystick
	var sprint: SprintButton = $HUD/SprintButton
	sprint.configure(tuning.sprint)
	player.sprint_button = sprint
	joystick.session_ended.connect(player.interrupt_input)
	var camera: Camera2D = $Actors/Player/Camera2D
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = tuning.camera.smoothing_speed
	camera.limit_smoothed = true
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	camera.reset_smoothing()
	WorldState.state_replaced.connect(_restore_player)
	SaveService.before_save.connect(_sync_position)
	SaveService.load_game()
	_restore_player()
	chapter = Chapter.new()
	chapter.name = "Act1Director"
	add_child(chapter)
	chapter.configure(self, tuning)
	scent_view = chapter.scent
	dialogue_bubble = chapter.bubble
	text_sequence = chapter.sequence
	act2 = SecondChapter.new()
	act2.name = "Act2Director"
	add_child(act2)
	act2.configure(self, tuning)
	act3 = preload("res://scripts/core/act3_director.gd").new()
	act3.name = "Act3Director"
	add_child(act3)
	act3.configure(self, tuning)
	discovery_note = DiscoveryNote.new()
	discovery_note.name = "DiscoveryNote"
	$HUD.add_child(discovery_note)
	discovery_note.configure(tuning.discovery, WorldState)
	set_process(OS.is_debug_build())
	last_sample_tick = Time.get_ticks_usec()
	print("HUI_READY map=", map_size, " spawn=", player.position, " viewport=", get_viewport_rect().size)

func _sync_position() -> void:
	if is_instance_valid(player):
		WorldState.update_player_position(player.position)

func _restore_player() -> void:
	player.position = WorldState.get_player_position()
	previous_position = player.position
	player.get_node("Camera2D").reset_smoothing()

func _configure_keyboard() -> void:
	var keys := {"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S, "sprint": KEY_SHIFT}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action, event)

func _fit_camera() -> void:
	if not is_instance_valid(player):
		return
	var camera: Camera2D = $Actors/Player/Camera2D
	var visible := get_viewport_rect().size
	var minimum_zoom := maxf(visible.x / map_size.x, visible.y / map_size.y)
	camera.zoom = Vector2.ONE * maxf(tuning.camera.zoom, minimum_zoom)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(map_size.x)
	camera.limit_bottom = int(map_size.y)

func _add_obstacle(item: Dictionary) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(item.position[0], item.position[1])
	body.name = item.type.capitalize() + str($Actors.get_child_count())
	var visual := ForestVisual.new()
	visual.kind = item.type
	visual.radius = item.radius
	visual.variant = int(item.variant)
	body.add_child(visual)
	if item.type == "water":
		var polygon := CollisionPolygon2D.new()
		polygon.polygon = visual.contour(Vector2.ZERO, Vector2(item.radius, item.radius * 0.8), item.variant)
		body.add_child(polygon)
	else:
		var collision := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = item.radius * (0.3 if item.type == "tree" else 0.82)
		collision.shape = shape
		body.add_child(collision)
	$Actors.add_child(body)

func _add_boundaries() -> void:
	var rectangles := [Rect2(-100, -100, map_size.x + 200, 124), Rect2(-100, map_size.y - 24, map_size.x + 200, 124), Rect2(-100, 0, 124, map_size.y), Rect2(map_size.x - 24, 0, 124, map_size.y)]
	for rectangle in rectangles:
		var body := StaticBody2D.new()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rectangle.size
		collision.shape = shape
		body.position = rectangle.get_center()
		body.add_child(collision)
		$Boundaries.add_child(body)

func _process(_delta: float) -> void:
	var tick := Time.get_ticks_usec()
	var wall_delta := (tick - last_sample_tick) / 1000000.0
	last_sample_tick = tick
	if not is_instance_valid(player) or not DisplayServer.window_is_focused():
		_reset_sample()
		return
	sample_elapsed += wall_delta
	sample_frames.append(wall_delta * 1000)
	sample_distance += player.position.distance_to(previous_position)
	previous_position = player.position
	if player.get_slide_collision_count() > 0:
		collision_frames += 1
	if player.sprint_requested:
		sprint_frames += 1
	if is_instance_valid(chapter) and chapter.scent.active:
		scent_frames += 1
		if chapter.scent.has_visible_source():
			visible_scent_frames += 1
	if (is_instance_valid(act2) and act2.choice_panel.active) or (is_instance_valid(act3) and act3.choice_panel.active):
		choice_frames += 1
	if sample_elapsed >= tuning.performance.sample_interval_seconds:
		sample_frames.sort()
		var p95 := sample_frames[mini(int(sample_frames.size() * 0.95), sample_frames.size() - 1)]
		var average := sample_frames.size() / sample_elapsed
		print("HUI_PERF fps=%.2f p95_ms=%.2f max_ms=%.2f frames=%d seconds=%.2f distance=%.1f collisions=%d sprint_frames=%d scent_frames=%d visible_scent_frames=%d choice_frames=%d position=(%.1f,%.1f)" % [average, p95, sample_frames[-1], sample_frames.size(), sample_elapsed, sample_distance, collision_frames, sprint_frames, scent_frames, visible_scent_frames, choice_frames, player.position.x, player.position.y])
		sample_elapsed = 0
		sample_frames.clear()
		sample_distance = 0
		collision_frames = 0
		sprint_frames = 0
		scent_frames = 0
		visible_scent_frames = 0
		choice_frames = 0

func _reset_sample() -> void:
	last_sample_tick = Time.get_ticks_usec()
	sample_elapsed = 0
	sample_frames.clear()
	sample_distance = 0
	collision_frames = 0
	sprint_frames = 0
	scent_frames = 0
	visible_scent_frames = 0
	choice_frames = 0
	if is_instance_valid(player):
		previous_position = player.position

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED]:
		_reset_sample()
