extends Node2D

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, -0.08, Vector2(1.3, 0.7))
	draw_circle(Vector2.ZERO, 60, Color(Color("#b49b73"), 0.28))
	for index in 24:
		var angle := index * TAU / 24
		var point := Vector2(cos(angle), sin(angle)) * (48 + sin(index * 2.4) * 7)
		draw_line(point, point + Vector2(cos(angle + 0.5), sin(angle + 0.5)) * 15, Color(Color("#a28c65"), 0.7), 2, true)
	draw_arc(Vector2.ZERO, 42, 0.1, 2.9, 32, Color(Color("#b77d55"), 0.35), 3, true)
