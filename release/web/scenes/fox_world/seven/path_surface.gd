extends Node2D
## A soft shoulder and a worn centre follow the existing collision-surveyed roads.
const MAP = preload("res://data/fox_world_m5/c1/routes.json")
const BANDS := [-1.,-.64,0.,.57,1.]
const OPACITY := [0.,.31,.5,.36,0.]
func _draw()->void:
	for road:Array in MAP.data.roads:
		var knots:Array=[MAP.data.anchors[road[0]]]+road[2]+[MAP.data.anchors[road[1]]]
		var samples:=PackedVector2Array()
		for i in range(1,knots.size()):
			var a:=Vector2(knots[i-1][0],knots[i-1][1])
			var b:=Vector2(knots[i][0],knots[i][1])
			var steps:=maxi(1,ceili(a.distance_to(b)/32.))
			for j in steps:samples.append(a.lerp(b,float(j)/steps))
		samples.append(Vector2(knots[-1][0],knots[-1][1]))
		var last:=PackedVector2Array()
		var last_colors:=PackedColorArray()
		for i in samples.size():
			var p:=samples[i]
			var normal:=samples[maxi(i-1,0)].direction_to(samples[mini(i+1,samples.size()-1)]).orthogonal()
			var width:=49.+7.*sin(p.x*.012+p.y*.008)
			var points:=PackedVector2Array()
			var colors:=PackedColorArray()
			for j in BANDS.size():
				points.append(p+normal*(width*BANDS[j]+4.*sin(p.x*.021)))
				var pigment:=Color("#efcd87")
				pigment.a=OPACITY[j]*(.82+.18*sin(p.x*.015+p.y*.012))
				colors.append(pigment)
			if i>0:
				for j in range(BANDS.size()-1):
					draw_polygon(PackedVector2Array([last[j],last[j+1],points[j+1],points[j]]),PackedColorArray([last_colors[j],last_colors[j+1],colors[j+1],colors[j]]))
			last=points
			last_colors=colors
