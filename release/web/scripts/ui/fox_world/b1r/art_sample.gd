class_name RArtSample
extends CreekRegionReview
## Independent art study, reuses the untouched B1 actor/physics/camera/state machinery.
@export_enum("390", "450", "560") var tree_size := "450"
var palette := .65
var ground_marks := RArtEcologyGround.new()
var layer_access: RArtLayerAccess
var load_metrics: Dictionary = {}

func load_composition(_variant: String) -> bool:
	var started := Time.get_ticks_usec()
	layout = FoxWorldContracts.read_json("res://data/fox_world_m5/b1r/layout.json")
	var schema := FoxWorldContracts.read_json("res://data/fox_world_m5/b1r/layout.schema.json")
	errors = FoxWorldContracts.schema_errors(layout,schema,"R layout")
	if layout.get("sample_scope_id") != "hui.m5b1r.isolated_sample.20261130" or tree_size not in ["390","450","560"]:
		errors.append("R invalid sample or size")
	if not errors.is_empty():
		return false
	for use: Dictionary in layout.placements:
		if use.entity_instance_id == "creek.b1_ancient_01":
			use.display_height = int(tree_size)
		if use.collision == "tree_ground_circle":
			var ancient: bool = use.asset_id.contains("ancient")
			if ancient and use.collision_radius != 36 or not ancient and (use.collision_radius < 14 or use.collision_radius > 24):
				errors.append("R invalid trunk footprint")
	if not errors.is_empty():
		return false
	var projected := CreekRegionReview.project_contracts(layout)
	var config := RArtSampleContracts.new()
	config.documents = projected.documents.duplicate(true)
	for use: Dictionary in config.documents.asset_usage.bindings:
		use.review_basis.scope = RArtSampleContracts.BASIS
		use.review_basis.evidence = ["docs/fox_world_m5/b1r/sample/authorization.md","docs/fox_world_m5/b1r/proposal/binding_requests.json"]
	add_child(manager)
	if not manager.boot(null,config,"b1r_isolated_no_save"):
		errors = manager.diagnostics.duplicate()
		return false
	layer_access = RArtLayerAccess.new(manager._pack,manager.contracts)
	manager.resources = layer_access
	Engine.max_fps = 60
	actors.y_sort_enabled = true
	actors.name = "sample_foot_y_sort"
	add_child(actors)
	_build_ground()
	_build_stream()
	for use: Dictionary in layout.placements:
		if use.asset_id.contains("animation.fox"):
			_build_fox(use)
		elif use.layer in ["ysort","background"]:
			_build_prop(use)
	_build_boundaries()
	_build_camera()
	camera.offset = Vector2(0,-120)
	_build_hud()
	_build_debug()
	_configure_input()
	set_palette(palette)
	manager.session.update_fox("creek",player.position,Vector2.RIGHT)
	initialized = true
	load_metrics = {"synchronous_boot_ms":float(Time.get_ticks_usec()-started)/1000,"instances":layout.placements.size(),"hero_visible_height":int(tree_size),"cache":manager.resources.cache_stats(),"static_memory_bytes":OS.get_static_memory_usage()}
	print("B1R_READY size=",tree_size," instances=",layout.placements.size()," isolated=true load_ms=",load_metrics.synchronous_boot_ms)
	return true

func _build_ground() -> void:
	var paper: ColorRect = manager.resources.instantiate_entity(_placement("ground").entity_instance_id)
	paper.size = Vector2(2560,1440)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.z_index = -30
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/fox_world/b1r/paper.gdshader")
	paper.material = material
	add_child(paper)

func _build_stream() -> void:
	var source: ColorRect = manager.resources.instantiate_entity(_placement("stream").entity_instance_id)
	stream.z_index = -20
	add_child(stream)
	stream.configure(source,layout.stream_curve,float(layout.stream_cross_scale))
	var polygon := stream.collision_polygon()
	var body := StaticBody2D.new()
	body.name = "original_mask_projected_footprint_strips"
	# Local quads follow the same sampled mask edge. A winding ribbon need not form
	# a single globally triangulable polygon; do not enlarge it to a bounding rectangle.
	for i in range(stream.SEGMENTS):
		var quad := Geometry2D.convex_hull(PackedVector2Array([polygon[i],polygon[i+1],polygon[polygon.size()-i-2],polygon[polygon.size()-i-1]]))
		if quad.size()>1 and quad[0]==quad[-1]:
			quad.remove_at(quad.size()-1)
		var shape := CollisionPolygon2D.new()
		shape.polygon = quad
		body.add_child(shape)
		collision_records.append({"id":"water_strip_"+str(i),"kind":"water_polygon","polygon":quad})
	add_child(body)
	var display := ShaderMaterial.new()
	display.shader = preload("res://scripts/ui/fox_world/b1r/water_display.gdshader")
	stream.surface.material = display
	ground_marks.configure(layout,stream)
	ground_marks.z_index = -25
	add_child(ground_marks)

func _build_prop(use: Dictionary) -> void:
	super._build_prop(use)
	var sprite: Sprite2D = sprites[use.entity_instance_id]
	var layers := layer_access.texture_layers(use.entity_instance_id)
	if layers.is_empty():
		push_error("R missing source layers "+use.entity_instance_id)
		return
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/fox_world/b1r/field_ink.gdshader")
	material.set_shader_parameter("line_texture",layers.line)
	material.set_shader_parameter("mask_texture",layers.mask)
	material.set_shader_parameter("color_strength",palette)
	material.set_shader_parameter("texture_size",sprite.texture.get_size())
	material.set_shader_parameter("foot_v",float(manager.resources.metadata(use.asset_id).pivot[1]))
	material.set_shader_parameter("reveal_radius",Vector2(68,80)/sprite.scale.x)
	sprite.material = material
	if use.collision == "tree_ground_circle":
		if sprite not in _canopy:
			_canopy.append(sprite)
		var root_node: Node2D = roots[use.entity_instance_id]
		for child in root_node.get_children():
			if child is CollisionShape2D:
				child.shape.radius = use.collision_radius
		for record: Dictionary in collision_records:
			if record.id == use.entity_instance_id:
				record.radius = use.collision_radius

func _build_fox(use: Dictionary) -> void:
	super._build_fox(use)
	# Presentation normalization only: the inherited preview helper sizes the canvas
	# minus padding, whereas this sample compares actual visible subject heights.
	var texture: Texture2D = player.sprite.sprite_frames.get_frame_texture("idle",0)
	var visible := texture.get_image().get_used_rect()
	player.sprite.scale = Vector2.ONE*float(use.display_height)/float(visible.size.y)

func set_palette(amount: float) -> void:
	palette = clampf(amount,0,.65)
	for sprite: Sprite2D in sprites.values():
		sprite.material.set_shader_parameter("color_strength",palette)
	if player != null:
		player.color_strength = .18 if palette < .3 else 1.0
	stream.surface.material.set_shader_parameter("color_strength",palette)
	ground_marks.color_strength = palette
	ground_marks.queue_redraw()

func frame_view(fox_point: Vector2, camera_center: Vector2) -> void:
	player.position = fox_point
	player.velocity = Vector2.ZERO
	camera.offset = camera_center-fox_point
	camera.reset_smoothing()

func _build_hud() -> void:
	add_child(hud)
	var title := Label.new()
	title.position = Vector2(22,14)
	title.text = "洄 HUI · 独立 R 美术样板 / 古树 "+tree_size+"px / 待人工验收"
	title.add_theme_color_override("font_color",Color("314c4a"))
	title.add_theme_font_size_override("font_size",20)
	hud.add_child(title)
	var hint := Label.new()
	hint.position = Vector2(22,44)
	hint.text = "WASD/方向键移动 · P 线描/淡彩 · 1/2/3 尺寸重载 · F1 脚点碰撞 · 不存档"
	hint.add_theme_color_override("font_color",Color("536451"))
	hint.add_theme_font_size_override("font_size",15)
	hud.add_child(hint)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stream.touch_world(get_global_mouse_position())
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P:
			set_palette(.65 if palette < .3 else 0)
		elif event.keycode == KEY_F1:
			debug.visible = not debug.visible
		elif event.keycode in [KEY_1,KEY_2,KEY_3]:
			var files := {KEY_1:"tree_390",KEY_2:"art_sample",KEY_3:"tree_560"}
			get_tree().change_scene_to_file("res://scenes/fox_world/b1r/"+files[event.keycode]+".tscn")

func _exit_tree() -> void:
	# A rejected early configuration must also free its not-yet-parented fixture nodes.
	for node: Node in [manager,actors,stream,hud,debug,ground_marks]:
		if is_instance_valid(node) and node.get_parent()==null:
			node.free()
