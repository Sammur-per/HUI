extends Node2D
## One cached draw list per spatial sector; plants here are ground art only.
const LINE = preload("res://assets/fox_world/awaken51/ground_line.png")
const COLOR = preload("res://assets/fox_world/awaken51/ground_color.png")
var stamps: Array[Dictionary] = []
var touched: Dictionary = {}

func add_stamp(point: Vector2, tile: int, size: float) -> void:
	stamps.append({"point":point,"tile":tile,"size":size})

func discover(point: Vector2) -> void:
	for i in stamps.size():
		if not touched.has(i) and point.distance_squared_to(stamps[i].point)<2304.:
			touched[i]=true
			queue_redraw()

func _draw() -> void:
	for i in stamps.size():
		var stamp := stamps[i]
		var tile: int = stamp.tile
		var extent := Vector2(256,144)*float(stamp.size)
		var dest := Rect2(Vector2(stamp.point)-extent*Vector2(.5,.72),extent)
		var habitat:int=tile/2
		var uv := Rect2((habitat%4)*400,(habitat/4)*250,400,250)
		draw_texture_rect_region(LINE,dest,uv)
		draw_texture_rect_region(COLOR,dest,uv,Color(1,1,1,.42 if touched.has(i) else .22))
