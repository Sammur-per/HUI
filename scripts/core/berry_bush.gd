class_name BerryBush
extends Node2D

var data: Dictionary
var remaining := 3
var _leaf := PackedVector2Array()

func configure(definition: Dictionary) -> void:
	data = definition
	position = Vector2(data.position[0], data.position[1])
	for index in 40:
		var angle := index * TAU / 40
		_leaf.append(Vector2(cos(angle) * 47, sin(angle) * 29 - 18) * (1.0 + sin(angle * 5) * 0.08))
	queue_redraw()

func set_remaining(count: int) -> void:
	remaining = count
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(4, 4), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 47, Color(Color("#314c4a"), 0.12))
	draw_set_transform(Vector2.ZERO)
	if _leaf.is_empty():
		return
	draw_colored_polygon(_leaf, Color("#929c7c"))
	var outline := _leaf.duplicate()
	outline.append(_leaf[0])
	draw_polyline(outline, Color("#61735e"), 1.5, true)
	for index in 5:
		var x := (index - 2) * 13.0
		draw_line(Vector2(x, -7), Vector2(x + 6, -28), Color("#bbc2a1"), 1, true)
	var points := [Vector2(-21, -27), Vector2(3, -38), Vector2(25, -23)]
	for index in remaining:
		var point: Vector2 = points[index % points.size()]
		draw_circle(point, 7.5, Color("#bd7359"))
		draw_circle(point + Vector2(-2, -2), 2, Color("#e1ae81"))
