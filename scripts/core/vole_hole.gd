class_name VoleHole
extends Node2D

var data: Dictionary
var remaining := 1
var head_visible := false
var _head: Node2D

class VoleHead extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2(-10, -16), 5, Color("#9E8C70"))
		draw_circle(Vector2(10, -16), 5, Color("#9E8C70"))
		draw_circle(Vector2(0, -14), 12, Color("#B6A181"))
		draw_arc(Vector2(0, -14), 12, PI, TAU, 24, Color("#697362"), 1, true)
		draw_circle(Vector2(-5, -16), 1.8, Color("#314C4A"))
		draw_circle(Vector2(5, -16), 1.8, Color("#314C4A"))
		draw_circle(Vector2(0, -9), 2, Color("#655D4F"))

func configure(definition: Dictionary) -> void:
	data = definition
	position = Vector2(data.position[0], data.position[1])
	_head = VoleHead.new()
	_head.z_index = 1
	_head.hide()
	add_child(_head)

func _process(_delta: float) -> void:
	_head.visible = head_visible and remaining > 0

func _draw() -> void:
	# The opening remains after capture. No node is created per attempt.
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.55))
	draw_circle(Vector2.ZERO, 24, Color("#B9AA86"))
	draw_arc(Vector2.ZERO, 23, 0, TAU, 32, Color("#7F8168"), 1.5, true)
	draw_circle(Vector2(0, -2), 16, Color("#655D4F"))
	draw_set_transform(Vector2.ZERO)
	for index in 5:
		var point := Vector2(-28 + index * 13, 8 + sin(index * 2.1) * 4)
		draw_line(point, point + Vector2(3, -4), Color("#A4AD91"), 1, true)
