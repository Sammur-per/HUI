class_name RArtEcologyGround
extends Node2D
## Localized terrain marks: no blurred watercolour field, no stamp-grid terrain.
var layout: Dictionary = {}
var water: CreekStreamProjection
var path := PackedVector2Array()
var color_strength := .65

func configure(data: Dictionary, stream: CreekStreamProjection) -> void:
	layout = data
	water = stream
	var curve := Curve2D.new()
	curve.bake_interval = 7
	for i in data.main_path.size():
		var p := Vector2(data.main_path[i][0],data.main_path[i][1])
		var a: Array = data.main_path[maxi(i-1,0)]
		var b: Array = data.main_path[mini(i+1,data.main_path.size()-1)]
		var tangent := (Vector2(b[0],b[1])-Vector2(a[0],a[1]))*.16
		curve.add_point(p,-tangent,tangent)
	path = curve.get_baked_points()
	queue_redraw()

func ribbon(points: PackedVector2Array, half_width: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in points.size():
		var direction := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var n := Vector2(-direction.y,direction.x)
		var variation := 1.0+.05*sin(float(i)*.23)+.025*sin(float(i)*.79)
		left.append(points[i]+n*half_width*variation)
		right.append(points[i]-n*half_width*variation)
	right.reverse()
	left.append_array(right)
	return left

func _draw() -> void:
	if path.is_empty() or water == null:
		return
	draw_colored_polygon(ribbon(path,55),Color(.65,.56,.40,.04+.06*color_strength))
	# Worn path edges consist of short, irregular strokes; centre remains walkable paper.
	for side in [-1.0,1.0]:
		var line := PackedVector2Array()
		for i in path.size():
			var direction := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
			line.append(path[i]+Vector2(-direction.y,direction.x)*side*(53+3*sin(i*.31)))
		for i in range(0,line.size()-5,9):
			draw_polyline(line.slice(i,i+4),Color(.43,.45,.32,.20),.8,true)
	# Wet soil is confined to the R3 margin. The water itself is not repainted.
	for side in [-1.0,1.0]:
		var edge := PackedVector2Array()
		var outside := PackedVector2Array()
		for i in water.centers.size():
			var u := float(i)/water.SEGMENTS
			var half_width := water.bank_profile(u).y*water.cross_scale
			edge.append(water.center(u)+water.normal(u)*side*(half_width+3))
			outside.append(water.center(u)+water.normal(u)*side*(half_width+22+3*sin(i*.83)))
		for i in range(edge.size()-1):
			var band := Geometry2D.convex_hull(PackedVector2Array([edge[i],edge[i+1],outside[i+1],outside[i]]))
			if band.size()>1 and band[0]==band[-1]:
				band.remove_at(band.size()-1)
			draw_colored_polygon(band,Color(.40,.47,.32,.025+.10*color_strength))
		for i in range(2,edge.size()-3,5):
			draw_polyline(edge.slice(i,i+3),Color(.36,.42,.31,.25),.75,true)
			var p := outside[i]
			draw_line(p+Vector2(-3,-2),p+Vector2(3,1),Color(.41,.44,.34,.24),.8,true)
	# Contact shadows are narrow beneath feet, never large cloudy pads.
	for use: Dictionary in layout.placements:
		if use.layer not in ["ysort","background"]:
			continue
		var p := Vector2(use.position[0],use.position[1])
		var tree: bool = use.asset_id.contains("ancient")
		var radius: float = use.display_height*(.13 if tree else .24)
		draw_set_transform(p+Vector2(0,2),0,Vector2(1,.13))
		draw_circle(Vector2.ZERO,radius,Color(.32,.39,.27,.025+.045*color_strength))
	draw_set_transform(Vector2.ZERO)
	# Ecological ground cover lives around anchors, not a global uniform scatter.
	var anchors := [Vector2(1190,900),Vector2(760,1140),Vector2(720,770),Vector2(1400,590),Vector2(1470,1190),Vector2(850,965),Vector2(1530,1090),Vector2(1650,1090),Vector2(1570,810),Vector2(1660,580),Vector2(1470,410),Vector2(1080,560)]
	for anchor_index in anchors.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 651+anchor_index
		var anchor: Vector2 = anchors[anchor_index]
		for i in range(72):
			var angle := rng.randf()*TAU
			var radius := sqrt(rng.randf())
			var p := anchor+Vector2(cos(angle)*145,sin(angle)*58)*radius
			if water.water_contains(p):
				continue
			var tint := Color(.35,.43,.28,.13+rng.randf()*.13)
			if i%4 == 0:
				draw_arc(p,5,PI,TAU,7,tint,.7,true)
			elif i%4 == 1:
				draw_line(p,p+Vector2(7,2),tint,.7,true)
			else:
				for blade: Vector2 in [Vector2(-3,-5),Vector2(0,-8),Vector2(4,-4)]:
					draw_line(p,p+blade,tint,.7,true)
