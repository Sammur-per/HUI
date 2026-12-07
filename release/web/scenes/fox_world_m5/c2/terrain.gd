extends Node2D
## Ground geometry is static; Godot caches the draw list between redraws.
const MAP = preload("res://data/fox_world_m5/c1/routes.json")
const LAND = preload("res://data/fox_world_m5/c2/terrain.json")
const EDGES = preload("res://data/fox_world_m5/c2/boundaries.json")
const PATCH = preload("res://scenes/fox_world/seven/understory.gd")
const FAMILIES = {"den":[0,9,11],"trail":[1,10,7],"flower_glade":[2,7,1],"bird_wood":[3,10,11],"ancient_grove":[4,8,3],"creek":[5,3,1],"rock_slope":[6,5,9]}
var sectors: Dictionary = {}

func pair(v:Array)->Vector2:
	return Vector2(v[0],v[1])

func stamp(p: Vector2,family: int,variant: int,size: float)->void:
	if p.distance_to(pair(MAP.data.anchors.den))<530.:return
	if posmod(hash(Vector2i(p)),7)!=0:return
	var cell := Vector2i((p/512.).floor())
	if not sectors.has(cell):
		var sector := PATCH.new()
		sector.position = Vector2(cell)*512.
		sector.z_as_relative=false
		sector.z_index=-12
		add_child(sector)
		sectors[cell]=sector
	var sector:Node2D=sectors[cell]
	sector.add_stamp(p-sector.position,2*family+variant,size)

func reveal_path(p:Vector2)->void:
	var cell:=Vector2i((p/512.).floor())
	for dy in range(-1,2):
		for dx in range(-1,2):
			var sector:Node2D=sectors.get(cell+Vector2i(dx,dy))
			if sector: sector.discover(p-sector.position)

func build_groups()->void:
	var habitats:Dictionary=preload("res://data/fox_world_m5/c2/habitats.json").data
	for region in habitats:
		var anchor:=pair(MAP.data.anchors[region])
		var families:Array=FAMILIES[region]
		var i:=0
		for row in habitats[region]:
			var pos:=anchor+Vector2(row[1],row[2])
			var side:float=1 if i%3 else -1
			stamp(pos+Vector2(37*side,12+i%9),FAMILIES.keys().find(region),i%2,.50+.09*(i%4))
			i+=1
	# The centerline stays open. Alternate pockets and breaks along each road shoulder.
	for route in MAP.data.roads:
		var points: Array=[MAP.data.anchors[route[0]]]+route[2]+[MAP.data.anchors[route[1]]]
		for j in range(1,points.size()):
			var start:=pair(points[j-1])
			var finish:=pair(points[j])
			var normal:=(finish-start).normalized().orthogonal()
			var count:=maxi(1,roundi(start.distance_to(finish)/130.))
			for k in count:
				var t:float=(k+.35)/count
				var side:=1. if (k+j)%3 else -1.
				var pos:=start.lerp(finish,t)+normal*side*(75.+27.*sin(j*2.7+k))
				if pos.x>1450 and pos.x<2120 and pos.y>-50 and pos.y<1450:continue
				var region:String=route[0] if j*2<points.size() else route[1]
				stamp(pos,FAMILIES.keys().find(region),k%2,.54+.11*(j%3))
	# Keep new wetland fragments on the banks of the original channel.
	var wetland:Array=preload("res://data/fox_world_m5/b1r/layout.json").data.stream_curve
	for i in range(1,wetland.size()):
		for k in 4:
			var center:=pair(wetland[i-1]).lerp(pair(wetland[i]),(k+.4)/4.)
			if absf(center.y-630.)<75.:continue
			stamp(center+Vector2((-1 if k%2 else 1)*(154+10*k),12),5,k%2,.58+.08*(i%3))

func _ready()->void:
	add_to_group("seven_ground_art")
	build_groups()
	var base:=Polygon2D.new()
	base.polygon=PackedVector2Array([Vector2(-6500,-2300),Vector2(6000,-2300),Vector2(6000,2200),Vector2(-6500,2200)])
	base.material=ShaderMaterial.new()
	base.material.shader=preload("res://scenes/fox_world/seven/soil.gdshader")
	base.material.set_shader_parameter("soil_fields",preload("res://assets/fox_world/seven_art/soil_fields.png"))
	base.material.set_shader_parameter("plate_den",preload("res://assets/fox_world/approved210/soil_den.png"))
	base.material.set_shader_parameter("plate_trail",preload("res://assets/fox_world/approved210/soil_trail.png"))
	base.material.set_shader_parameter("plate_meadow",preload("res://assets/fox_world/approved210/soil_flower_glade.png"))
	base.material.set_shader_parameter("plate_birdwood",preload("res://assets/fox_world/approved210/soil_bird_wood.png"))
	base.material.set_shader_parameter("plate_grove",preload("res://assets/fox_world/approved210/soil_ancient_grove.png"))
	base.material.set_shader_parameter("plate_creek",preload("res://assets/fox_world/approved210/soil_creek.png"))
	base.material.set_shader_parameter("plate_slope",preload("res://assets/fox_world/approved210/soil_rock_slope.png"))
	var sites:=PackedVector2Array()
	for region in ["den","trail","flower_glade","bird_wood","ancient_grove","creek","rock_slope"]:
		sites.append(pair(MAP.data.anchors[region]))
	base.material.set_shader_parameter("sites",sites)
	base.show_behind_parent=true
	add_child(base)
	var paths := preload("res://scenes/fox_world/seven/path_surface.gd").new()
	paths.z_as_relative=false
	paths.z_index=-15
	add_child(paths)
