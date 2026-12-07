extends Node2D
## A single mesh of rooted leaf blades. UV.y is the distance from root to tip.
const WIND=preload("res://scenes/fox_world/seven/meadow_wind.gdshader")
var vertices:=PackedVector2Array()
var colors:=PackedColorArray()
var flexibility:=PackedVector2Array()
var triangles:=PackedInt32Array()

func _ready()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=70819
	# Open centre and east exit; uneven banks frame the walk instead of dividing it.
	for patch in [[-325,-85,90,32,24],[-220,110,102,40,36],[-70,88,73,23,17],[165,-97,126,34,42],[340,64,105,27,30],[475,-150,128,42,32],[725,62,130,34,33],[-435,120,76,35,22]]:
		for plant in int(patch[4]):
			var radius:=sqrt(rng.randf())
			var angle:=rng.randf_range(-PI,PI)
			var foot:=Vector2(patch[0],patch[1])+Vector2(cos(angle)*patch[2],sin(angle)*patch[3])*radius
			var height:=rng.randf_range(5.,15.)*(1.27-.48*radius)
			for leaf in rng.randi_range(3,6):
				blade(foot+Vector2(rng.randf_range(-2.,2.),0),height*rng.randf_range(.55,1.2),rng.randf_range(-.95,1.25),rng.randf_range(.75,1.65))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=flexibility
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var leaves:=MeshInstance2D.new()
	leaves.mesh=mesh
	leaves.material=ShaderMaterial.new()
	leaves.material.shader=WIND
	add_child(leaves)

func blade(foot:Vector2,h:float,lean:float,width:float)->void:
	var i:=vertices.size()
	var mid:=foot+Vector2(lean*h*.33,-h*.63)
	vertices.append_array(PackedVector2Array([foot,mid-Vector2(width,0),mid+Vector2(width,0),foot+Vector2(lean*h,-h)]))
	colors.append_array(PackedColorArray([Color("#89866a"),Color("#99977b"),Color("#d4cfaa"),Color("#b8b798")]))
	flexibility.append_array(PackedVector2Array([Vector2.ZERO,Vector2(0,.63),Vector2(1,.63),Vector2(0,1)]))
	triangles.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))
