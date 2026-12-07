extends Node2D
var records: Array = []
var zones: Array = []
func _draw() -> void:
	for row: Dictionary in records:
		var tint := Color(.52, .29, .20, .25)
		if row.has("polygon"):
			draw_colored_polygon(row.polygon, tint)
			var line: PackedVector2Array = row.polygon.duplicate()
			line.append(line[0])
			draw_polyline(line, Color(.40, .35, .25, .75), 1.5, true)
		elif row.kind == "circle":
			draw_circle(row.position, row.radius, tint)
			draw_arc(row.position, row.radius, 0, TAU, 48, Color(.40, .35, .25, .9), 1.5, true)
		else:
			draw_set_transform(row.position, PI / 2)
			var shape := CapsuleShape2D.new()
			shape.radius = 13
			shape.height = 88
			shape.draw(get_canvas_item(), tint)
			draw_set_transform(Vector2.ZERO)
	for i in zones.size():
		var zone: Dictionary = zones[i]
		var p := Vector2(zone.center[0], zone.center[1])
		draw_circle(p, 7, Color("b77d55"))
		draw_string(ThemeDB.fallback_font, p + Vector2(12, -8), str(i + 1) + " " + str(zone.name_zh), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("314c4a"))
