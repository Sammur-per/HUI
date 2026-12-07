extends "res://scripts/ui/fox_world/r2c3/forest.gd"
const TERRAIN = preload("res://scenes/fox_world_m5/c2/terrain.gd")
const ATLAS = preload("res://data/fox_world_m5/c1/routes.json")
const LAND = preload("res://data/fox_world_m5/c2/terrain.json")
var stream_body: StaticBody2D
var on_deck := false

func _build_boundaries() -> void:
	var floor_art := TERRAIN.new()
	floor_art.z_index = -32
	add_child(floor_art)
	for loop in TERRAIN.EDGES.data:
		var body := StaticBody2D.new()
		var edge := CollisionPolygon2D.new()
		edge.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
		var points := PackedVector2Array()
		for pair in loop: points.append(Vector2(pair[0],pair[1]))
		edge.polygon = points
		body.add_child(edge)
		add_child(body)

func _ready() -> void:
	await super._ready()
	if not resident_ready: return
	get_window().title="HUI Forest C2 Playtest"
	store.read_only = true
	camera.limit_left=-5120
	camera.limit_top=-1440
	camera.limit_right=5120
	camera.limit_bottom=1440
	var spawn:Array=ATLAS.data.anchors.den
	player.position=Vector2(spawn[0],spawn[1])
	_last_physics=player.position
	camera.reset_smoothing()
	_place_habitats()
	_frame_grove()
	stream_body=get_node("original_mask_projected_footprint_strips")
	_build_deck()
	print("C2_READY body=",player.get_script().resource_path," spawn=",player.position)

func _build_deck() -> void:
	var d:Dictionary=LAND.data.deck
	var left:=float(d.left)
	var right:=float(d.right)
	var y:=float(d.center_y)
	var half:=float(d.half_width)
	var deck := Sprite2D.new()
	deck.texture = preload("res://assets/fox_world/seven_art/bridge.svg")
	deck.position = Vector2((left+right)*.5,y-4)
	deck.scale = Vector2(.5,.5)
	deck.z_index = -2
	add_child(deck)
	for sign_y in [-1,1]:
		var rail:=StaticBody2D.new()
		var segment:=SegmentShape2D.new()
		segment.a=Vector2(left,y+half*sign_y)
		segment.b=Vector2(right,y+half*sign_y)
		var shape:=CollisionShape2D.new()
		shape.shape=segment
		rail.add_child(shape)
		add_child(rail)

var panorama_banks_active:=false

func _physics_process(delta:float) -> void:
	super._physics_process(delta)
	if not is_instance_valid(stream_body):return
	var d:Dictionary=LAND.data.deck
	var inside:=Rect2(d.left,d.center_y-d.half_width,d.right-d.left,2*d.half_width).has_point(player.position)
	if panorama_banks_active:
		on_deck=inside
		return
	if inside!=on_deck:
		on_deck=inside
		if inside: player.add_collision_exception_with(stream_body)
		else: player.remove_collision_exception_with(stream_body)

func water_action(verb:String,requested:Variant=null)->Dictionary:
	if on_deck:
		return {"ok":false,"reason":"above_water"}
	return super.water_action(verb,requested)
func _place_habitats()->void:
	var habitats:Dictionary=preload("res://data/fox_world_m5/c2/habitats.json").data
	for region in habitats:
		var chunk:=Node2D.new()
		chunk.name=region
		chunk.y_sort_enabled=true
		actors.add_child(chunk)
		var center:Array=ATLAS.data.anchors[region]
		chunk.position=Vector2(center[0],center[1])
		for row in habitats[region]:
			var id:String="creek."+str(row[0])
			var copy:Node2D=roots[id].duplicate()
			copy.name=str(row[0])
			copy.position=Vector2(row[1],row[2])
			chunk.add_child(copy)
			var sprite:Sprite2D=copy.get_child(0)
			sprite.material=sprite.material.duplicate()
			sprite.material.set_shader_parameter("color_strength",0.55)
			bind_habitat(region,row,id,copy,sprite)
			if id==ANCIENT:
				grove_hero=sprite
				_canopy.append(sprite)
			if id.ends_with("r_030") or id.ends_with("r_036"):
				if not copy is StaticBody2D:
					var foot:=StaticBody2D.new()
					var shape:=CollisionShape2D.new()
					var capsule:=CapsuleShape2D.new()
					capsule.radius=10
					capsule.height=68
					shape.shape=capsule
					shape.rotation=PI/2
					foot.add_child(shape)
					copy.add_child(foot)

var grove_hero:Sprite2D

func update_framing()->void:
	super.update_framing()
	if is_instance_valid(grove_hero):
		var approach:=1.-smoothstep(100.,520.,player.global_position.distance_to(grove_hero.global_position))
		camera.offset.y=minf(camera.offset.y,resting_offset.y-44.*approach)

var grove_branches:Array[Node2D]=[]
var grove_origin:=Vector2.ZERO
func _frame_grove()->void:
	grove_origin=grove_hero.global_position-sprites[ANCIENT].global_position
	for original_branch in branches:
		var branch:=QUIET_BOUGH.new()
		branch.reach=original_branch.reach
		branch.width=original_branch.width
		branch.seed_value=original_branch.seed_value
		branch.z_index=original_branch.z_index
		branch.position=Vector2(original_branch.get_meta("origin"))+grove_origin
		branch.set_meta("origin",branch.position)
		grove_branches.append(branch)
		add_child(branch)

func position_planes(delta:float)->void:
	super.position_planes(delta)
	if not is_instance_valid(grove_hero):return
	var shift:=camera.get_screen_center_position()-anchor-grove_origin
	for branch in grove_branches:
		branch.position=Vector2(branch.get_meta("origin"))-shift*near_parallax
		var covers:bool=branch.covers(player.position-Vector2(0,30)) or branch.covers(player.position-Vector2(0,12))
		branch.modulate.a=move_toward(branch.modulate.a,.32 if covers else 1.,delta*3.2)


func bind_habitat(_region:String,_row:Array,_id:String,_copy:Node2D,_sprite:Sprite2D)->void:
	pass
