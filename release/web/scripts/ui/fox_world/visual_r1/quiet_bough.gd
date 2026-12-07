extends "res://scripts/ui/fox_world/visual_r1/bough.gd"
## Keep the strongest edge and leave the illuminated side open on fine twigs.
func _draw() -> void:
	rng.seed=seed_value
	outlines.clear()
	bounds=Rect2(Vector2.ZERO,Vector2.ZERO)
	# Continue the large limb beyond the forest boundary. Its butt must never
	# appear as a squared-off end when the camera rises through the crown.
	var upper:=reach.y>0.
	var length_to_edge:=800. if upper else 510.
	var origin:=-reach.normalized()*length_to_edge
	origin.y=-length_to_edge if upper else length_to_edge
	if upper:origin.x=-160.
	var shoulder:=origin.lerp(Vector2.ZERO,.55)+Vector2(-40.,0.)
	var neck:=-reach.normalized()*width*2.4
	var rim:=PackedVector2Array()
	var rim_light:=PackedVector2Array()
	for i in range(29):
		var t:=i/28.
		var point:=origin.bezier_interpolate(shoulder,neck,Vector2.ZERO,t)
		var tangent:=origin.bezier_derivative(shoulder,neck,Vector2.ZERO,t)
		var edge:=tangent.orthogonal().normalized()*lerpf(width*1.75,width*1.04,t)
		rim.append(point+edge)
		rim_light.append(point-edge)
	var trunk:=rim.duplicate()
	var back:=rim_light.duplicate()
	back.reverse()
	trunk.append_array(back)
	draw_colored_polygon(trunk,Color("#e5ddc9"))
	draw_polyline(rim,Color("#82745f"),1.5,true)
	draw_polyline(rim_light,Color("#a69c82"),.85,true)
	for band:float in [.27,.63]:
		var vein:=PackedVector2Array()
		for i in range(2,27):
			vein.append(rim[i].lerp(rim_light[i],band+.065*sin(i*.28+band)))
		draw_polyline(vein,Color("#ae9e81"),.9,true)
	register_outline(trunk)
	limb(Vector2.ZERO,reach,width,3)

func limb(start: Vector2, axis: Vector2, radius: float, order: int) -> void:
	var normal := axis.orthogonal().normalized()
	var sweep := normal * axis.length() * rng.randf_range(-.23,.23)
	var c1 := start + axis*.34 + sweep
	var c2 := start + axis*.71 + sweep*.53
	var points := PackedVector2Array()
	var shade := PackedVector2Array()
	var light := PackedVector2Array()
	for j in range(17):
		var t := j/16.
		var point := start.bezier_interpolate(c1,c2,start+axis,t)
		var tangent := start.bezier_derivative(c1,c2,start+axis,t)
		var edge := tangent.orthogonal().normalized()*radius*pow(1.015-t,.83)
		points.append(point)
		shade.append(point+edge)
		light.append(point-edge)
	var hull := shade.duplicate()
	var reverse := light.duplicate()
	reverse.reverse()
	hull.append_array(reverse)
	draw_colored_polygon(hull,Color("#e5ddc9"))
	draw_polyline(shade,Color("#82745f"),clampf(radius*.055,.74,1.65),true)
	if radius>3.:
		draw_polyline(light.slice(2,13),Color("#a69c82"),.85,true)
	if radius>7.:
		for band:float in [.28,.66]:
			var grain := PackedVector2Array()
			var first := 1 if band<.5 else 6
			for j in range(first,first+7):
				grain.append(shade[j].lerp(light[j],band+.09*sin(j*.46)))
			draw_polyline(grain,Color("#ae9e81"),1.,true)
	register_outline(hull)
	if order>0:
		# Remove the middle side shoot from each secondary fork. Keep long leaders.
		var joints := [6,11,15] if order!=2 else [7,15]
		for j in joints.size():
			var joint:int=joints[j]
			var turn:=rng.randf_range(.43,.88)*(-1 if (j+order)%2 else 1)
			var tangent:=points[joint]-points[joint-1]
			var next_axis:=tangent.normalized().rotated(turn)*axis.length()*rng.randf_range(.41,.55)
			limb(points[joint],next_axis,radius*.42,order-1)
	else:
		for j:int in [4,9,14]:
			var stem:Vector2=(points[j]-points[j-1]).normalized().rotated(-.69 if j==9 else .64)*rng.randf_range(18,30)
			var root_point:=points[j]
			var side:=stem.orthogonal()*.19
			var blade:=PackedVector2Array([root_point,root_point+stem*.3+side,root_point+stem*.64+side*.7,root_point+stem,root_point+stem*.58-side,root_point+stem*.22-side*.65])
			draw_colored_polygon(blade,Color("#c8c9ad"))
			draw_line(root_point,root_point+stem*.68,Color("#8c8e73"),.76,true)
			register_outline(blade)

func register_outline(hull:PackedVector2Array) -> void:
	outlines.append(hull)
	for p in hull:bounds=bounds.expand(p)
