class_name PaperGlyph
extends Control

var icon_id := "paw"
var ink := Color("#B77D55")
var faint := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var scale_factor := minf(size.x, size.y) / 100.0
	draw_set_transform(size / 2, 0, Vector2.ONE * scale_factor)
	var color := Color(ink, 0.25 if faint else 0.9)
	var line := 2.1
	match icon_id:
		"book":
			draw_polyline(PackedVector2Array([Vector2(0, -22), Vector2(-10, -28), Vector2(-32, -23), Vector2(-32, 24), Vector2(-10, 19), Vector2(0, 26), Vector2(10, 19), Vector2(32, 24), Vector2(32, -23), Vector2(10, -28), Vector2(0, -22), Vector2(0, 26)]), color, line, true)
			for y in [-10, 2, 14]:
				draw_line(Vector2(-25, y), Vector2(-8, y - 2), color, line, true)
				draw_line(Vector2(8, y - 2), Vector2(25, y), color, line, true)
		"drop":
			var points := PackedVector2Array([Vector2(0, -36)])
			for index in 25:
				var angle := -PI * 0.2 + index * PI * 1.4 / 24.0
				points.append(Vector2(cos(angle) * 19, sin(angle) * 19 + 10))
			draw_colored_polygon(points, color)
		"settings":
			draw_arc(Vector2.ZERO, 24, 0, TAU, 36, color, line, true)
			draw_arc(Vector2.ZERO, 9, 0, TAU, 24, color, line, true)
			for index in 8:
				var direction := Vector2.from_angle(index * TAU / 8)
				draw_line(direction * 25, direction * 36, color, line, true)
		"paw":
			draw_set_transform(size / 2, -0.16, Vector2(scale_factor, scale_factor * 0.8))
			draw_arc(Vector2(0, 12), 23, 0, TAU, 40, color, line, true)
			for point in [Vector2(-28, -12), Vector2(-10, -28), Vector2(12, -28), Vector2(29, -10)]:
				draw_arc(point, 8, 0, TAU, 20, color, line, true)
		"leaf":
			draw_polyline(PackedVector2Array([Vector2(-30, 30), Vector2(-31, 2), Vector2(-12, -25), Vector2(32, -35), Vector2(29, 9), Vector2(6, 31), Vector2(-30, 30)]), color, line, true)
			draw_line(Vector2(-34, 37), Vector2(22, -25), color, line, true)
			for index in 3:
				draw_line(Vector2(-20 + index * 13, 22 - index * 15), Vector2(-24 + index * 14, 1 - index * 12), color, 1.4, true)
		"ripple", "scent", "hearing":
			for index in 3:
				var radius := 13.0 + index * 13
				draw_arc(Vector2(-12, 0) if icon_id == "hearing" else Vector2.ZERO, radius, -1.2 if icon_id == "hearing" else 0, 1.2 if icon_id == "hearing" else TAU, 48, color, line, true)
			if icon_id == "scent":
				draw_line(Vector2(-15, 2), Vector2(14, -2), color, line, true)
		"acorn":
			draw_arc(Vector2(0, 2), 27, 0, PI, 36, color, line, true)
			draw_line(Vector2(-27, 2), Vector2(-27, -13), color, line, true)
			draw_line(Vector2(27, 2), Vector2(27, -13), color, line, true)
			draw_arc(Vector2(0, -13), 27, PI, TAU, 36, color, line, true)
			draw_line(Vector2(-27, -8), Vector2(27, -8), color, line, true)
			draw_line(Vector2(0, -40), Vector2(7, -47), color, line, true)
			for index in 4:
				draw_line(Vector2(-22 + index * 12, -12), Vector2(-12 + index * 10, -28), color, 1, true)
		"moon":
			draw_arc(Vector2.ZERO, 34, 0.3, TAU - 0.6, 50, color, line, true)
			draw_arc(Vector2(13, -6), 27, 0.6, TAU - 0.3, 50, color, line, true)
		"star":
			var points := PackedVector2Array()
			for index in 11:
				points.append(Vector2.from_angle(-PI / 2 + index * PI / 5) * (36 if index % 2 == 0 else 16))
			draw_polyline(points, color, line, true)
		"eyes":
			for x in [-23, 23]:
				draw_arc(Vector2(x, 0), 15, 0, TAU, 30, color, line, true)
				draw_circle(Vector2(x - 4, 0), 4, color)
		"tree":
			draw_line(Vector2(0, 35), Vector2(0, -10), color, line, true)
			draw_arc(Vector2(0, -13), 30, 0, TAU, 40, color, line, true)
			draw_line(Vector2.ZERO, Vector2(15, -13), color, line, true)
		"marker":
			draw_polyline(PackedVector2Array([Vector2(-12, 28), Vector2(-12, -35), Vector2(12, -35), Vector2(12, 28), Vector2(0, 42), Vector2(-12, 28)]), color, line, true)
			draw_line(Vector2(-12, -19), Vector2(12, -19), color, line, true)
