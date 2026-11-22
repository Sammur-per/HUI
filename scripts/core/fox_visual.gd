class_name FoxVisual
extends Node2D

var sprite := Sprite2D.new()
var phase := 0.0
var settings: Dictionary

func configure(tuning: Dictionary) -> void:
	settings = tuning
	sprite.texture = load("res://assets/fox/fox_sheet.png")
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	# Each sheet cell has equal margins; use a stable footprint for all directions.
	sprite.scale = Vector2.ONE * (settings.height / (sprite.texture.get_height() / 2.0))
	sprite.position = Vector2(0, -settings.height * 0.38)
	queue_redraw()

func animate(facing: Vector2, speed: float, delta: float) -> void:
	if not is_instance_valid(sprite) or settings.is_empty():
		return
	sprite.frame = 0 if facing.y > 0 else 1
	if facing.x != 0:
		sprite.frame = 2 if facing.x < 0 else 3
	if speed > 0.05:
		phase += delta * settings.walk_frequency * clampf(speed, 0.4, 1.0)
		sprite.rotation = sin(phase) * deg_to_rad(settings.sway_degrees)
		sprite.position.y = -settings.height * 0.38 - absf(sin(phase)) * settings.bob_height
	else:
		phase = 0
		sprite.rotation = 0
		sprite.position.y = -settings.height * 0.38

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 23, Color(Color("#314c4a"), 0.14))
