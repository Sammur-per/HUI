extends Node2D
## Open chain: the last and first points form the mouth, never a collision segment.
var WALL := PackedVector2Array([
	Vector2(387,-184),Vector2(348,-177),Vector2(305,-157),Vector2(264,-139),
	Vector2(225,-115),Vector2(179,-103),Vector2(143,-117),Vector2(98,-141),
	Vector2(38,-153),Vector2(-27,-150),Vector2(-83,-140),Vector2(-139,-119),
	Vector2(-175,-80),Vector2(-188,-32),Vector2(-186,19),Vector2(-169,65),
	Vector2(-130,99),Vector2(-68,116),Vector2(12,118),Vector2(83,107),
	Vector2(136,82),Vector2(177,42),Vector2(211,20),Vector2(250,6),
	Vector2(292,-18),Vector2(327,-44),Vector2(371,-66),Vector2(411,-78)])
const MOUTH := Vector2(399,-130)
var plates:Array[Polygon2D]=[]
var geometry_ready:=false
# Position-driven door zone: surface paths cannot reveal or collide with buried walls.
const EXIT_AXIS := Vector2(0.9467727448,-0.3219027332)
const EXIT_LENGTH := 80.0
const ENTRY_HALF_WIDTH := 68.0
var underground := true
var previous_foot := Vector2.ZERO
var has_previous_foot := false

func exit_progress(local_foot:Vector2)->float:
	return (local_foot-MOUTH).dot(EXIT_AXIS)

func exit_lateral(local_foot:Vector2)->float:
	return absf((local_foot-MOUTH).cross(EXIT_AXIS))

func section_coverage(local_foot:Vector2)->float:
	return 1.0-smoothstep(-90.0,EXIT_LENGTH,exit_progress(local_foot)) if underground else 0.0

func _set_underground(value:bool)->void:
	underground=value
	get_node("soil_wall").collision_layer=1 if value else 0
	get_node("soil_wall").collision_mask=1 if value else 0
# Widen normal clearance around the existing sloping passage centreline.
func passage_point(point:Vector2)->Vector2:
	var blend:=smoothstep(92.,235.,point.x)
	var centre:=MOUTH.y+(MOUTH.x-point.x)*.43
	return Vector2(point.x,centre+(point.y-centre)*(1.+.28*blend))

func _ready()->void:
	for i in WALL.size():
		WALL[i]=passage_point(WALL[i])
	var wall:=StaticBody2D.new()
	wall.name="soil_wall"
	var segments:=ConcavePolygonShape2D.new()
	var pairs:=PackedVector2Array()
	for i in WALL.size()-1:
		pairs.append(WALL[i])
		pairs.append(WALL[i+1])
	segments.segments=pairs
	var outline:=CollisionShape2D.new()
	outline.shape=segments
	wall.add_child(outline)
	add_child(wall)
	for plate in [preload("res://assets/fox_world/awaken51/section.png"),preload("res://assets/fox_world/awaken51/ink.png")]:
		var face:=Polygon2D.new()
		face.texture=plate
		var points:=PackedVector2Array()
		var uv:=PackedVector2Array()
		var strips:Array[PackedInt32Array]=[]
		for col in 25:
			var x:=col*64.
			# Register the nest and the raised eastern mouth to their physical footpoints.
			var rise:=120.*smoothstep(560.,1430.,x)
			for y in [0.,1024.]:
				points.append(passage_point(Vector2((x-507.)*.44,(y-761.)*.44+rise)))
				uv.append(Vector2(x,y))
			if col: strips.append(PackedInt32Array([col*2-2,col*2,col*2+1,col*2-1]))
		face.polygon=points
		face.uv=uv
		face.polygons=strips
		add_child(face)
		plates.append(face)
	exposure(1.,1.)
	geometry_ready=true

func contains(world_point:Vector2)->bool:
	return underground and Geometry2D.is_point_in_polygon(to_local(world_point),WALL)

func rest_available(world_point:Vector2)->bool:
	var p:=to_local(world_point)
	return contains(world_point) and p.x<138. and p.y>-85.
# Each exposure has its own drawing layer. Soil geometry stays resident at all stages.
var contours:=0.99
var detail:=1.0
func exposure(lines:float,fine:float)->void:
	contours=lines
	detail=fine
	if plates.size()==2:
		plates[0].modulate.a=fine*.84
		plates[1].modulate.a=lines*(1.-fine*.66)

# A historical surface save may occupy a newly drawn wall. Let that body leave
# the overlap without changing its stored coordinate or removing any obstacle.
var exiting_old_overlap:=false
func clear_of_wall(world_point:Vector2)->bool:
	var foot:=to_local(world_point)+Vector2(0,-5)
	for i in WALL.size()-1:
		if Geometry2D.get_closest_point_to_segment(foot,WALL[i],WALL[i+1]).distance_squared_to(foot)<225.:return false
	return true

func restore_foot(body:CharacterBody2D)->void:
	var foot := to_local(body.global_position)
	_set_underground(Geometry2D.is_point_in_polygon(foot,WALL) or (exit_progress(foot)<EXIT_LENGTH and exit_progress(foot)>-90.0 and exit_lateral(foot)<ENTRY_HALF_WIDTH))
	previous_foot=foot
	has_previous_foot=true
	modulate.a=section_coverage(foot)
	visible=modulate.a>0.0
	if not underground:return
	if not clear_of_wall(body.global_position):
		body.add_collision_exception_with(get_node("soil_wall"))
		exiting_old_overlap=true

func update_foot(body:CharacterBody2D)->void:
	var foot := to_local(body.global_position)
	var progress := exit_progress(foot)
	if underground and progress>=EXIT_LENGTH and exit_lateral(foot)<ENTRY_HALF_WIDTH:
		_set_underground(false)
	elif not underground and has_previous_foot:
		# Only inward crossing of the actual mouth gate may enter the underground.
		if exit_progress(previous_foot)>=EXIT_LENGTH and progress<EXIT_LENGTH and exit_lateral(foot)<ENTRY_HALF_WIDTH:
			_set_underground(true)
	modulate.a=section_coverage(foot)
	visible=modulate.a>0.0
	previous_foot=foot
	has_previous_foot=true
	if exiting_old_overlap and clear_of_wall(body.global_position):
		body.remove_collision_exception_with(get_node("soil_wall"))
		exiting_old_overlap=false
