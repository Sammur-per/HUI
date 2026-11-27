class_name FoxPlayer
extends CharacterBody2D

@onready var _world_state: Node = get_node("/root/WorldState")
var record_to_world_state := true
var joystick: HuiJoystick
var move_speed: float
var facing := Vector2.DOWN
var visual: FoxVisual
var sprint_button: SprintButton
var sprint_requested := false
var current_speed := 0.0
var sprint_multiplier: float
var sprint_accel_time: float
var sprint_decel_time: float
var shift_requires_release := false

func configure(tuning: Dictionary) -> void:
	move_speed = tuning.player.move_speed
	current_speed = move_speed
	sprint_multiplier = tuning.player.sprint_speed_multiplier
	sprint_accel_time = tuning.player.sprint_accel_time
	sprint_decel_time = tuning.player.sprint_decel_time
	var shape := CircleShape2D.new()
	shape.radius = tuning.player.collision_radius
	$CollisionShape2D.shape = shape
	visual = $Visual
	visual.configure(tuning.fox)

func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	var shift_down := Input.is_action_pressed("sprint")
	if not shift_down:
		shift_requires_release = false
	var request := false
	if DisplayServer.window_is_focused():
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if is_instance_valid(joystick) and joystick.direction.length() > direction.length():
			direction = joystick.direction
		request = (shift_down and not shift_requires_release) or (is_instance_valid(sprint_button) and sprint_button.held)
	if request != sprint_requested:
		sprint_requested = request
		if OS.is_debug_build():
			print("HUI_SPRINT active=", sprint_requested, " joystick_finger=", joystick.finger, " sprint_finger=", sprint_button.finger)
	if is_instance_valid(sprint_button):
		sprint_button.show_keyboard_press(shift_down and not shift_requires_release and DisplayServer.window_is_focused())
	var target_speed := move_speed * (sprint_multiplier if sprint_requested else 1.0)
	var transition_time := sprint_accel_time if sprint_requested else sprint_decel_time
	current_speed = move_toward(current_speed, target_speed, move_speed * (sprint_multiplier - 1.0) * delta / transition_time)
	velocity = direction.limit_length() * current_speed
	move_and_slide()
	if record_to_world_state:
		_world_state.update_player_position(position)
	if direction.length_squared() > 0.001:
		if absf(direction.x) > absf(direction.y):
			facing = Vector2(signf(direction.x), 0)
		else:
			facing = Vector2(0, signf(direction.y))
	visual.animate(facing, get_real_velocity().length() / move_speed, delta)

func interrupt_input() -> void:
	sprint_requested = false
	current_speed = move_speed
	shift_requires_release = true
	if is_instance_valid(sprint_button):
		sprint_button.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		interrupt_input()
