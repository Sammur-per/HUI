extends Node2D
## Session-local route study. Travel and rendering share one world-space polyline.
const REGIONS = preload("res://data/fox_world_m5/regions.json")
const ROUTES = preload("res://data/fox_world_m5/c1/routes.json")
const SCALE := 0.111
const INK := Color("#454937")
const MUTED := Color("#747760")
const TOUR := ["trail","flower_glade","creek","rock_slope","ancient_grove","bird_wood","trail","bird_wood","ancient_grove","creek","ancient_grove","rock_slope","creek","flower_glade","trail","den"]
var colors := ["#c9ac87","#c4b699","#d4bd9d","#a3ad91","#a7a183","#a3b8a8","#b8ad9c"]
var anchors := {}
var labels := {}
var bounds := {}
var roads := {}
var place: String
var destination := ""
var fox := Vector2.ZERO
var steps := PackedVector2Array()
var visited := {}
var capture := false
var tour_index := 0
var frames := 0
var elapsed := 0.0

func point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])

func paper(p: Vector2) -> Vector2:
	return Vector2(640,357) + p * SCALE

func _ready() -> void:
	for region in REGIONS.data.regions:
		var b: Array = region.bounds
		bounds[region.region_id] = Rect2(b[0], b[1], b[2], b[3])
		labels[region.region_id] = region.name_zh
	for id in ROUTES.data.anchors:
		anchors[id] = point(ROUTES.data.anchors[id])
	for edge in ROUTES.data.roads:
		var line := PackedVector2Array([anchors[edge[0]]])
		for knot in edge[2]:
			line.append(point(knot))
		line.append(anchors[edge[1]])
		roads[edge[0] + "/" + edge[1]] = line
	place = ROUTES.data.spawn
	fox = anchors[place]
	visited[place] = true
	capture = "--c1-review" in OS.get_cmdline_user_args()

func region_at(p: Vector2) -> String:
	var pass_area := PackedVector2Array()
	for v in ROUTES.data.grove_pass_triangle:
		pass_area.append(point(v))
	if Geometry2D.is_point_in_polygon(p, pass_area):
		return "ancient_grove"
	for id in bounds:
		if bounds[id].has_point(p):
			return id
	return ""

func take_road(target: String) -> bool:
	if not destination.is_empty():
		return false
	var forward := place + "/" + target
	var backward := target + "/" + place
	if roads.has(forward):
		steps = roads[forward].duplicate()
	elif roads.has(backward):
		steps = roads[backward].duplicate()
		steps.reverse()
	else:
		return false
	steps.remove_at(0)
	destination = target
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for id in anchors:
			if paper(anchors[id]).distance_to(event.position) <= 44:
				take_road(id)
				break

func _process(delta: float) -> void:
	if capture and destination.is_empty() and tour_index < TOUR.size():
		if not take_road(TOUR[tour_index]):
			get_tree().quit(2)
			return
		tour_index += 1
	var budget := delta * (3200.0 if capture else 880.0)
	while budget > 0 and not steps.is_empty():
		var next := steps[0]
		var distance := fox.distance_to(next)
		fox = fox.move_toward(next, budget)
		var actual := region_at(fox)
		if actual != place and actual != destination:
			push_error("Route outside its two regions: " + actual)
			get_tree().quit(3)
			return
		visited[actual] = true
		if distance > budget:
			break
		budget -= distance
		steps.remove_at(0)
		if steps.is_empty():
			place = destination
			destination = ""
			print("C1 arrival ",place," ",fox)
	queue_redraw()
	if capture:
		elapsed += delta
		frames += 1
		if frames % 6 == 1:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://build/c1_frames/%04d.png" % frames)
		if tour_index == TOUR.size() and destination.is_empty():
			print("C1 visited=",visited.size()," legs=",tour_index," simulated_seconds=",elapsed)
			get_tree().quit()

func label(p: Vector2, s: String, size: int, color := INK) -> void:
	draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("#f2ead8"))
	label(Vector2(72,78),"洄   /   七区域森林",38)
	label(Vector2(74,118),"溪谷与山口之间的步行路网",20,MUTED)
	var i := 0
	for id in bounds:
		var b: Rect2 = bounds[id]
		draw_rect(Rect2(paper(b.position),b.size*SCALE),Color(colors[i]))
		i += 1
	var triangle := PackedVector2Array()
	for v in ROUTES.data.grove_pass_triangle:
		triangle.append(paper(point(v)))
	draw_colored_polygon(triangle,Color(colors[4]))
	for key in roads:
		var points := PackedVector2Array()
		for p in roads[key]:
			points.append(paper(p))
		draw_polyline(points,Color("#efe5cd"),6,true)
		draw_polyline(points,Color("#776b52"),1.4,true)
	for id in anchors:
		var p := paper(anchors[id])
		draw_circle(p,5,INK,true,-1,true)
		label(p+Vector2(9,-11),labels[id],22)
	var f := paper(fox)
	draw_circle(f,9,Color("#f6ebcb"),true,-1,true)
	draw_circle(f,5,Color("#a64e2d"),true,-1,true)
	label(Vector2(74,596),"当前位置   " + str(labels.get(region_at(fox),"")) + "     ·     已踏入 %d / 7" % visited.size(),22)
	label(Vector2(74,640),"点击相邻地名或节点行走。赭色标记为狐狸当前位置。",18,MUTED)
