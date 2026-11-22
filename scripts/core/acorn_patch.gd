class_name AcornPatch
extends Node2D

var data: Dictionary
var remaining := 1

func configure(definition: Dictionary) -> void:
	data = definition
	position = Vector2(data.position[0], data.position[1])
	queue_redraw()

func set_remaining(count: int) -> void:
	remaining = count
	queue_redraw()

func _draw() -> void:
	var soil := PackedVector2Array()
	for index in 32:
		var angle := index * TAU / 32
		soil.append(Vector2(cos(angle) * 36, sin(angle) * 19) * (1 + sin(angle * 5) * 0.09))
	draw_colored_polygon(soil, Color("#b49a78"))
	for index in 9:
		var point := Vector2(sin(index * 7.1) * 27, cos(index * 4.3) * 10)
		draw_line(point, point + Vector2(4, -1), Color("#8e795f"), 1, true)
	if remaining > 0:
		# A small stylized cone with overlapping scales, partly in the new soil.
		var cone := PackedVector2Array([Vector2(-9, 6), Vector2(-11, -2), Vector2(-5, -13), Vector2(1, -19), Vector2(8, -9), Vector2(12, 1), Vector2(7, 8)])
		draw_colored_polygon(cone, Color("#a37f50"))
		for row in 4:
			var y := -11.0 + row * 5
			var half := 3.0 + row * 1.4
			draw_line(Vector2(-half, y), Vector2(0, y + 3), Color("#d3b77c"), 1.3, true)
			draw_line(Vector2(0, y + 3), Vector2(half, y), Color("#d3b77c"), 1.3, true)
