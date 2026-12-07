class_name CreekGround
extends Node2D
var layout: Dictionary = {}
var path_points := PackedVector2Array()

func configure(data: Dictionary) -> void:
	layout = data
	var curve := Curve2D.new()
	curve.bake_interval = 8
	var points: Array = data.main_path
	for i in points.size():
		var p := Vector2(points[i][0], points[i][1])
		var before := Vector2(points[maxi(0, i - 1)][0], points[maxi(0, i - 1)][1])
		var after := Vector2(points[mini(points.size() - 1, i + 1)][0], points[mini(points.size() - 1, i + 1)][1])
		var tangent := (after - before) * .18
		curve.add_point(p, -tangent, tangent)
	path_points = curve.get_baked_points()
	queue_redraw()

func _draw() -> void:
	if path_points.is_empty():
		return
	# Soft pigment over the registered soil base; no square terrain image stamping.
	for pass_index in range(8):
		var width := 174.0 - pass_index * 11.0
		var alpha := .018 + pass_index * .010
		draw_polyline(path_points, Color(.91, .85, .69, alpha), width, true)
	for pass_index in range(3):
		draw_polyline(path_points, Color(.96, .90, .76, .09), 74.0 - pass_index * 6, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 74031
	for i in range(175):
		var p := Vector2(rng.randf_range(160, 2410), rng.randf_range(180, 1320))
		var opening := Vector2(layout.spawn[0], layout.spawn[1])
		if p.distance_to(opening) < 360 or p.y > 750 and rng.randf() < .55:
			continue
		var nearest := INF
		for point: Vector2 in path_points:
			nearest = minf(nearest, p.distance_to(point))
		if nearest < 65:
			continue
		var tint := Color(.39, .49, .32, rng.randf_range(.12, .24))
		for blade in range(3):
			var base := p + Vector2(blade * 3, 0)
			draw_line(base, base + Vector2(rng.randf_range(-3, 3), -rng.randf_range(4, 9)), tint, .8, true)
	for use: Dictionary in layout.placements:
		if use.layer != "ysort" or use.display_height < 45 or use.asset_id.contains("animation"):
			continue
		var radius: float = use.display_height * (.22 if use.asset_id.contains("ancient") else .30)
		draw_set_transform(Vector2(use.position[0], use.position[1]) + Vector2(0, 1), 0, Vector2(1, .22))
		draw_circle(Vector2.ZERO, radius, Color(.33, .40, .28, .095))
	draw_set_transform(Vector2.ZERO)
	# Restrained light washes in the opening, not a persistent spotlight on the fox.
	var opening := Vector2(layout.spawn[0], layout.spawn[1])
	for i in range(3):
		var origin := opening + Vector2(-170 + i * 125, -450)
		draw_colored_polygon(PackedVector2Array([origin, origin + Vector2(28, 0), origin + Vector2(195, 490), origin + Vector2(68, 490)]), Color(.98, .93, .79, .026))
