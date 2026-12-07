extends Node2D
## Broken woodland ridgelines on the far bank, with open sky between stands.
func _draw() -> void:
	for stand in [[Vector2(560,645),330.,98.,.4],[Vector2(1050,580),345.,116.,1.7],
			[Vector2(1600,540),285.,105.,3.3],[Vector2(2110,655),370.,150.,5.2]]:
		var center:Vector2=stand[0]
		var width:float=stand[1]
		var height:float=stand[2]
		var phase:float=stand[3]
		var ridge:=PackedVector2Array()
		var base:=PackedVector2Array()
		for i in range(101):
			var t:=i/100.
			var x:float=(t-.5)*width*2.
			var taper:=pow(sin(t*PI),1.5)
			var lobes:=.64+.17*sin(t*27.+phase)+.10*sin(t*59.-phase)+.045*sin(t*181.)
			var floor_y:=14.*sin(t*7.+phase)
			ridge.append(center+Vector2(x,floor_y-height*taper*lobes))
			base.append(center+Vector2(x,floor_y+2.*taper))
		base.reverse()
		draw_colored_polygon(ridge+base,Color("#e2e1d0"))
		draw_polyline(ridge,Color("#c4c7b3"),1.2,true)
		# Interrupted trunk lines suggest trees through an opening; the base stays soft.
		for i in range(12,88,5):
			var foot:=base[100-i]
			var top:=ridge[i]
			var length:float=(foot.y-top.y)*.45
			var stem:=foot.lerp(top,.14+.08*sin(i))
			draw_line(stem,stem+Vector2(2.,-length),Color("#c9cbb9"),.95,true)
			draw_line(stem+Vector2(1.,-length*.4),stem+Vector2(6.,-length*.76),Color("#c9cbb9"),.8,true)
