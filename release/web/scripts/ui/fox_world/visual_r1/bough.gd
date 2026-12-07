extends Node2D
## A single cached ink drawing. Every twig tapers along its own Bezier tangent.
var seed_value := 13
var reach := Vector2(260,-180)
var width := 18.0
var ink := Color("#787567")
var stock := Color("#e3decb")
var leaf := Color("#c9cbb5")
var rng := RandomNumberGenerator.new()
var bounds := Rect2()
var outlines: Array[PackedVector2Array] = []

func _draw() -> void:
	rng.seed = seed_value
	outlines.clear()
	bounds = Rect2(Vector2.ZERO,Vector2.ZERO)
	limb(Vector2.ZERO,reach,width,3)

func limb(start: Vector2, axis: Vector2, radius: float, order: int) -> void:
	var normal := axis.orthogonal().normalized()
	var bend := normal * axis.length() * rng.randf_range(-.24,.24)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var centers := PackedVector2Array()
	for i in range(13):
		var t := i/12.0
		var center := start + axis*t + bend*sin(t*PI)
		var edge := (axis+bend*PI*cos(t*PI)).orthogonal().normalized()*radius*pow(1.02-t,.78)
		left.append(center+edge)
		right.append(center-edge)
		centers.append(center)
	right.reverse()
	var hull := left+right
	draw_colored_polygon(hull,stock)
	draw_polyline(left,ink,maxf(.85,radius*.05),true)
	draw_polyline(right,ink,.85,true)
	if radius>5:
		for band in [.23,.51,.78]:
			var bark := PackedVector2Array()
			for j in range(1,10): bark.append(left[j].lerp(right[12-j],band+.085*sin(j*.65+band*3.)))
			draw_polyline(bark,Color("#aa9f86"),.9,true)
	outlines.append(hull)
	for point in hull: bounds=bounds.expand(point)
	if order>0:
		for i in range(3):
			var angle := rng.randf_range(.46,.92)*(-1 if (i+order)%2 else 1)
			limb(centers[5+3*i],axis.rotated(angle)*rng.randf_range(.39,.55),radius*.42,order-1)
	else:
		for i in [3,6,8,11]:
			var stem := axis.normalized().rotated((1 if i%2 else -1)*.7)*rng.randf_range(14,30)
			var side := stem.orthogonal()*.22
			var base := centers[i]
			var blade := PackedVector2Array([base,base+stem*.24+side*.82,base+stem*.57+side,base+stem,base+stem*.64-side*.73,base+stem*.29-side])
			draw_colored_polygon(blade,leaf)
			draw_line(base,base+stem*.82,ink,.75,true)
			outlines.append(blade)
			for point in blade: bounds=bounds.expand(point)

func covers(world_point: Vector2) -> bool:
	var p := to_local(world_point)
	if not bounds.grow(16).has_point(p):return false
	for hull in outlines:
		if Geometry2D.is_point_in_polygon(p,hull):return true
	return false
