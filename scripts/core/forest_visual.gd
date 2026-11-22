class_name ForestVisual
extends Node2D

const INK := Color("#526457")
var kind := "ground"
var radius := 40.0
var variant := 0
var map_size := Vector2.ZERO
var seed_value := 0

func _draw() -> void:
	match kind:
		"ground": _draw_ground()
		"tree": _draw_tree()
		"rock": _draw_rock()
		"water": _draw_water()

func _outline(points: PackedVector2Array, fill: Color, width := 1.5) -> void:
	draw_colored_polygon(points, fill)
	var edge := points.duplicate()
	edge.append(points[0])
	draw_polyline(edge, Color(INK, 0.58), width, true)

func contour(center: Vector2, extent: Vector2, phase: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in 48:
		var angle := TAU * index / 48.0
		var wobble := 1.0 + 0.06 * sin(angle * 5 + phase) + 0.035 * cos(angle * 7 - phase)
		points.append(center + Vector2(cos(angle), sin(angle)) * extent * wobble)
	return points

func _draw_ground() -> void:
	draw_rect(Rect2(Vector2.ZERO, map_size), Color("#f1e6ce"))
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for index in 1800:
		var point := Vector2(random.randf_range(12, map_size.x - 12), random.randf_range(12, map_size.y - 12))
		draw_line(point, point + Vector2(random.randf_range(2, 7), -1), Color(Color("#b3a788"), 0.16), 1, true)
	for index in 300:
		var point := Vector2(random.randf_range(35, map_size.x - 35), random.randf_range(35, map_size.y - 35))
		draw_set_transform(point, random.randf_range(-PI, PI))
		if index % 3 == 0:
			_outline(PackedVector2Array([Vector2(-5, 0), Vector2(0, -3), Vector2(7, 0), Vector2(0, 3)]), Color(Color("#c6a373"), 0.55), 0.7)
		else:
			draw_polyline(PackedVector2Array([Vector2(-5, 0), Vector2(-3, -6), Vector2.ZERO, Vector2(2, -8), Vector2(4, 0)]), Color(Color("#8f9b7b"), 0.45), 1, true)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2(24, 24), map_size - Vector2(48, 48)), Color(Color("#a4ad91"), 0.55), false, 2)
	for index in range(40, int(map_size.x), 45):
		for y in [18.0, map_size.y - 18]:
			draw_line(Vector2(index, y), Vector2(index + 5, y + 10), Color(Color("#8f9b7b"), 0.7), 2, true)
	for index in range(40, int(map_size.y), 45):
		for x in [18.0, map_size.x - 18]:
			draw_line(Vector2(x, index), Vector2(x + 8, index + 5), Color(Color("#8f9b7b"), 0.7), 2, true)

func _draw_tree() -> void:
	var crown := Vector2(0, -radius * 1.2)
	draw_colored_polygon(contour(Vector2(8, 3), Vector2(radius * 0.9, radius * 0.32), variant), Color(Color("#314c4a"), 0.12))
	_outline(PackedVector2Array([Vector2(-10, 0), Vector2(-7, -radius * 1.4), Vector2(7, -radius * 1.4), Vector2(12, 0), Vector2(2, -3)]), Color("#987c5b"))
	var colors := [Color("#a4ad91"), Color("#959f80"), Color("#b4b08c"), Color("#a2ac91")]
	_outline(contour(crown, Vector2(radius, radius * 0.94), variant), colors[variant])
	draw_arc(crown + Vector2(-radius * 0.15, -radius * 0.15), radius * 0.5, 3.5, 5.7, 20, Color(Color("#eee3c8"), 0.5), 2, true)
	draw_arc(crown + Vector2(radius * 0.16, radius * 0.15), radius * 0.5, 0.3, 2.3, 20, Color(INK, 0.18), 2, true)
	for index in 7:
		var angle := index * 2.4 + variant
		var point := crown + Vector2(cos(angle), sin(angle)) * radius * 0.6
		draw_line(point, point + Vector2(4, -4), Color(Color("#ede2c5"), 0.36), 2, true)

func _draw_rock() -> void:
	draw_colored_polygon(contour(Vector2(5, 3), Vector2(radius * 1.1, radius * 0.65), variant), Color(Color("#314c4a"), 0.12))
	_outline(contour(Vector2(0, -radius * 0.25), Vector2(radius, radius * 0.72), variant), Color("#a5aa99"))
	draw_arc(Vector2(-radius * 0.1, -radius * 0.2), radius * 0.5, 3.3, 5.5, 12, Color("#e2dfc9"), 3, true)
	draw_line(Vector2(radius * 0.15, -radius * 0.5), Vector2(radius * 0.4, 0), Color(INK, 0.3), 1, true)

func _draw_water() -> void:
	_outline(contour(Vector2.ZERO, Vector2(radius, radius * 0.8), variant), Color("#c2c9ae"), 5)
	draw_colored_polygon(contour(Vector2.ZERO, Vector2(radius - 7, radius * 0.8 - 7), variant), Color("#9cbbb3"))
	for index in 5:
		var points := PackedVector2Array()
		for sample in 20:
			var x := lerpf(-radius * 0.6, radius * 0.6, sample / 19.0)
			points.append(Vector2(x, (index - 2) * radius * 0.23 + sin(x * 0.04 + index) * 3))
		draw_polyline(points, Color(Color("#e8e5ce"), 0.65), 1.5, true)
