extends B2PlayableForest
## Optional presentation in an independent playable scene. Actors and physics stay in world space.
@export_enum("A","B","C","D") var edition := "D"
@export_range(1.0,3.0) var pigment_gain := 2.22
@export_range(1.0,1.5) var pigment_chroma := 1.22
@export_range(450,560) var ancient_height := 560
@export_range(0.0,0.15) var distant_parallax := .075
@export_range(0.0,0.12) var near_parallax := .055
const PLATE := preload("res://scripts/ui/fox_world/visual_r1/plate.gdshader")
const BOUGH := preload("res://scripts/ui/fox_world/visual_r1/bough.gd")
const ANCIENT := "creek.b1_ancient_01"
var original: Dictionary = {}
var graded: Dictionary = {}
var distant: Array[Sprite2D] = []
var groves := preload("res://scripts/ui/fox_world/visual_r1/distant_groves.gd").new()
var branches: Array[Node2D] = []
var old_scale := Vector2.ONE
var anchor := Vector2(1190,760)
var ready_visual := false
func _ready() -> void:
	await super._ready()
	if not play_ready:return
	for use: Dictionary in layout.placements:
		var id: String = use.entity_instance_id
		if not sprites.has(id):continue
		var sprite: Sprite2D = sprites[id]
		original[id] = sprite.material
		var mat := ShaderMaterial.new()
		mat.shader = PLATE
		for param in ["line_texture","mask_texture","texture_size","foot_v","reveal_radius"]:
			mat.set_shader_parameter(param,sprite.material.get_shader_parameter(param))
		mat.set_shader_parameter("pigment_gain",pigment_gain)
		mat.set_shader_parameter("chroma",pigment_chroma)
		graded[id] = mat
		if use.layer=="background":distant.append(sprite)
	groves.z_index=-22
	add_child(groves)
	old_scale=sprites[ANCIENT].scale
	# Three near-plane boughs frame clearings, cropped by the moving camera.
	for spec in [[Vector2(390,1410),Vector2(270,-350),28.0],[Vector2(1810,1190),Vector2(-435,-185),35.0],[Vector2(1020,520),Vector2(-255,137),20.0]]:
		var bough:=BOUGH.new()
		bough.position=spec[0]; bough.reach=spec[1]; bough.width=spec[2]
		bough.seed_value=17+branches.size()*37
		bough.set_meta("origin",bough.position)
		bough.z_index=8
		add_child(bough);branches.append(bough)
	ready_visual=true
	set_edition(edition)

func set_edition(value:String) -> void:
	assert(value in ["A","B","C","D"])
	edition=value
	if not ready_visual:return
	var depth:=value in ["C","D"]
	var color_on:=value in ["B","D"]
	for id:String in original:
		var sprite:Sprite2D=sprites[id]
		sprite.material=graded[id] if color_on else original[id]
		sprite.material.set_shader_parameter("color_strength",_visible_colors.get(id,0.0))
		if id==ANCIENT:sprite.material.set_shader_parameter("knowledge_complete",exploration.has_knowledge(id))
	var hero:Sprite2D=sprites[ANCIENT]
	hero.scale=old_scale*(float(ancient_height)/450.0 if depth else 1.0)
	hero.material.set_shader_parameter("reveal_radius",Vector2(68,80)/hero.scale.x)
	ground.base_material.set_shader_parameter("earth_pigment",1.8 if color_on else 1.0)
	stream.surface.material.set_shader_parameter("water_pigment",1.75 if color_on else 1.0)
	for branch in branches:branch.visible=depth
	position_planes(1.0)
	for sprite:Sprite2D in _canopy:
		var uv:Vector2=(sprite.to_local(player.global_position+Vector2(0,-36))-sprite.offset)/sprite.texture.get_size()
		sprite.material.set_shader_parameter("fox_uv",uv)
		sprite.material.set_shader_parameter("reveal",float(player.position.y<sprite.get_parent().position.y-8 and Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv)))

func position_planes(delta:float) -> void:
	var depth:=edition in ["C","D"]
	groves.visible=depth
	var offset:=camera.get_screen_center_position()-anchor
	groves.position=offset*distant_parallax*1.45
	for sprite in distant:
		sprite.position=offset*distant_parallax if depth else Vector2.ZERO
		sprite.self_modulate=Color(.97,.97,.93,.75) if depth else Color.WHITE
	for branch in branches:
		if not depth:continue
		branch.position=Vector2(branch.get_meta("origin"))-offset*near_parallax
		var covered:bool=branch.covers(player.position-Vector2(0,30)) or branch.covers(player.position-Vector2(0,12))
		branch.modulate.a=move_toward(branch.modulate.a,.32 if covered else 1.0,delta*3.2)

func _process(delta:float) -> void:
	super._process(delta)
	if ready_visual:position_planes(delta)
