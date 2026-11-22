class_name ScriptedMother
extends Node2D

var _sprite := Sprite2D.new()
var _height := 130.0
var _phase := 0.0
var _frames: Array[AtlasTexture] = []

func configure(height: float) -> void:
	_height = height
	var sheet := load("res://assets/fox/mother_sheet.png")
	# The approved drawing has unequal row heights. Explicit atlas regions avoid
	# showing the front-view paws above either side-view frame.
	for region in [Rect2(0, 0, 634, 660), Rect2(635, 0, 634, 660), Rect2(0, 674, 634, 566), Rect2(635, 674, 634, 566)]:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = region
		frame.filter_clip = true
		_frames.append(frame)
	_set_frame(0)
	_sprite.position.y = -height * 0.42
	add_child(_sprite)
	queue_redraw()

func pose(direction: Vector2, moving: bool, delta: float) -> void:
	var frame := 0 if direction.y >= 0 else 1
	if absf(direction.x) > absf(direction.y):
		frame = 2 if direction.x < 0 else 3
	_set_frame(frame)
	if moving:
		_phase += delta * 7
		_sprite.rotation = sin(_phase) * 0.02
		_sprite.position.y = -_height * 0.42 - absf(sin(_phase)) * 1.5
	else:
		_sprite.rotation = 0

func _set_frame(index: int) -> void:
	_sprite.texture = _frames[index]
	_sprite.scale = Vector2.ONE * _height / _frames[index].region.size.y

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 30, Color(Color("#314c4a"), 0.12))
