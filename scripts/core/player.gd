class_name FoxPlayer
extends CharacterBody2D

var joystick: HuiJoystick
var move_speed: float
var facing := Vector2.DOWN
var visual: FoxVisual

func configure(tuning: Dictionary) -> void:
	move_speed = tuning.player.move_speed
	var shape := CircleShape2D.new()
	shape.radius = tuning.player.collision_radius
	$CollisionShape2D.shape = shape
	visual = $Visual
	visual.configure(tuning.fox)

func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if DisplayServer.window_is_focused():
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if is_instance_valid(joystick) and joystick.direction.length() > direction.length():
			direction = joystick.direction
	velocity = direction.limit_length() * move_speed
	move_and_slide()
	if direction.length_squared() > 0.001:
		if absf(direction.x) > absf(direction.y):
			facing = Vector2(signf(direction.x), 0)
		else:
			facing = Vector2(0, signf(direction.y))
	visual.animate(facing, get_real_velocity().length() / move_speed, delta)
