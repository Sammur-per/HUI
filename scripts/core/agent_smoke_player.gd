extends CharacterBody2D

const Visual = preload("res://scripts/core/fox_visual.gd")
var visual: Node2D
var facing := Vector2.DOWN

func _ready() -> void:
	visual = Visual.new()
	add_child(visual)
	visual.configure({"height": 130.0, "walk_frequency": 9.0, "sway_degrees": 3.0, "bob_height": 3.0})

func _physics_process(delta: float) -> void:
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	velocity = direction.normalized() * 240.0
	if not direction.is_zero_approx():
		facing = direction
	move_and_slide()
	visual.animate(facing, velocity.length() / 240.0, delta)
