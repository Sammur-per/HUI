class_name CreekRegionReview
extends Node2D
## M5-B1 scene staging only; reusable M4-B actor unchanged, no save calls.
const ActorScript = preload("res://scripts/ui/m4b_actor.gd")
@export_enum("a", "b") var composition := "a"
var manager := FoxWorldManager.new()
var layout: Dictionary = {}
var actors := Node2D.new()
var player: CharacterBody2D
var camera: Camera2D
var stream := CreekStreamProjection.new()
var sprites: Dictionary = {}
var roots: Dictionary = {}
var collision_records: Array[Dictionary] = []
var hud := CanvasLayer.new()
var debug := Node2D.new()
var initialized := false
var errors: Array[String] = []
var elapsed := 0.0
var _bounds_cache: Dictionary = {}
var _canopy: Array[Sprite2D] = []
var _sync_elapsed := 0.0

func _ready() -> void:
	if not load_composition(composition):
		push_error("B1 configuration rejected: " + "; ".join(errors))

func load_composition(variant: String) -> bool:
	if variant not in ["a", "b"]:
		return false
	if initialized:
		return false # Scene replacement preserves ownership; no cross-layout state mutation.
	composition = variant
	layout = FoxWorldContracts.read_json("res://data/fox_world_m5/b1/layout_" + variant + ".json")
	var schema := FoxWorldContracts.read_json("res://data/fox_world_m5/b1/layout.schema.json")
	errors = FoxWorldContracts.schema_errors(layout, schema, "B1 layout")
	if layout.get("map_size") != [2560.0, 1440.0] or layout.get("stream_source_size") != [430.0, 300.0]:
		errors.append("B1 map and original R3 viewport dimensions are fixed")
	if not errors.is_empty():
		return false
	var config := project_contracts(layout)
	add_child(manager)
	if not manager.boot(null, config, "b1_review"):
		errors = manager.diagnostics.duplicate()
		return false
	Engine.max_fps = 60
	actors.name = "ground_foot_y_sort"
	actors.y_sort_enabled = true
	add_child(actors)
	_build_ground()
	_build_stream()
	for placement: Dictionary in layout.placements:
		if placement.asset_id.contains("animation.fox"):
			_build_fox(placement)
		elif placement.layer in ["ysort", "background"]:
			_build_prop(placement)
	_build_boundaries()
	_build_camera()
	_build_hud()
	_build_debug()
	_configure_input()
	manager.session.update_fox("creek", player.position, Vector2.RIGHT)
	initialized = true
	print("B1_READY variant=", composition, " instances=", layout.placements.size(), " source=42da045 other_regions=false")
	return true

static func project_contracts(data: Dictionary) -> FoxWorldContracts:
	var config := FoxWorldContracts.new()
	config.documents.world.entities = []
	config.documents.asset_usage.bindings = []
	for region: Dictionary in config.documents.regions.regions:
		region.entity_ids = []
	for placement: Dictionary in data.placements:
		config.documents.world.entities.append({"entity_instance_id": placement.entity_instance_id, "region_id": "creek", "position": placement.position.duplicate(), "behavior_profile_id": null})
		var actions: Array = ["idle", "walk"] if placement.asset_id.contains("animation.fox") else ["preview"] if placement.layer == "configuration" else ["inspect"]
		config.documents.asset_usage.bindings.append({"entity_instance_id": placement.entity_instance_id, "asset_id": placement.asset_id, "display_height": placement.display_height, "allowed_actions": actions,
			"fallback_action": "idle" if placement.asset_id.contains("animation.fox") else null,
			"collision_usage": {"purpose": "none" if placement.collision == "none" else "ground_footprint_fixture", "profile": placement.collision},
			"scene_usage": FoxWorldAssetAccess.SCOPE,
			"review_basis": {"asset_sha256": placement.asset_sha256, "evidence": ["asset_library/reports/m4b/source_permission.md", "docs/fox_world_m5/b1/design.md"], "scope": "M5-A authorization; foundation preview only; no production approval"}})
	for region: Dictionary in config.documents.regions.regions:
		if region.region_id == "creek":
			for placement: Dictionary in data.placements:
				region.entity_ids.append(placement.entity_instance_id)
	var audio_ids := {"forest_audio": "creek.b1_forest_audio_01", "creek_audio": "creek.b1_creek_audio_01", "awakening_audio": "creek.b1_awakening_audio_01"}
	var env: Dictionary = config.documents.audio.environments[0]
	env.beds[0].entity_instance_id = audio_ids.forest_audio
	env.beds[1].entity_instance_id = audio_ids.creek_audio
	env.events[0].entity_instance_id = audio_ids.awakening_audio
	return config

func _placement(kind: String) -> Dictionary:
	for row: Dictionary in layout.placements:
		if row.entity_instance_id == "creek.b1_" + kind + "_01":
			return row
	return {}

func _build_ground() -> void:
	var use := _placement("ground")
	var ground: ColorRect = manager.resources.instantiate_entity(use.entity_instance_id)
	ground.size = Vector2(layout.map_size[0], layout.map_size[1])
	ground.material.set_shader_parameter("tile_size", ground.size)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.z_index = -30
	add_child(ground)
	var wash := ColorRect.new()
	wash.size = ground.size
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.z_index = -29
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/fox_world/ground_wash.gdshader")
	material.set_shader_parameter("map_size", ground.size)
	material.set_shader_parameter("awakening_center", Vector2(layout.spawn[0], layout.spawn[1]))
	wash.material = material
	add_child(wash)
	var marks := CreekGround.new()
	marks.z_index = -28
	marks.configure(layout)
	add_child(marks)

func _build_stream() -> void:
	var source: ColorRect = manager.resources.instantiate_entity(_placement("stream").entity_instance_id)
	stream.z_index = -20
	add_child(stream)
	stream.configure(source, layout.stream_curve, float(layout.stream_cross_scale))
	var body := StaticBody2D.new()
	body.name = "r3_deep_water_footprint"
	var shape := CollisionPolygon2D.new()
	shape.polygon = stream.collision_polygon()
	body.add_child(shape)
	add_child(body)
	collision_records.append({"id": "stream", "kind": "water_polygon", "polygon": shape.polygon})

func _build_prop(use: Dictionary) -> void:
	var result := manager.resources.resolve_entity(use.entity_instance_id)
	var texture: Texture2D = result.resource
	var root_node: Node2D = StaticBody2D.new() if use.collision != "none" else Node2D.new()
	root_node.name = use.entity_instance_id.replace(".", "_")
	root_node.position = Vector2(use.position[0], use.position[1])
	root_node.z_index = -3 if use.layer == "background" else 0
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = -texture.get_size() * Vector2(result.pivot[0], result.pivot[1])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _bounds_cache.has(use.asset_id):
		_bounds_cache[use.asset_id] = texture.get_image().get_used_rect()
	var bounds: Rect2i = _bounds_cache[use.asset_id]
	sprite.scale = Vector2.ONE * float(use.display_height) / float(bounds.size.y)
	sprite.rotation = deg_to_rad(use.rotation_degrees)
	sprite.modulate = Color(1, 1, 1, use.opacity)
	if use.asset_id.contains("ancient"):
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/ui/fox_world/canopy_reveal.gdshader")
		material.set_shader_parameter("texture_size", texture.get_size())
		material.set_shader_parameter("foot_v", float(result.pivot[1]))
		material.set_shader_parameter("reveal_radius", Vector2(68, 80) / sprite.scale.x)
		sprite.material = material
		_canopy.append(sprite)
	root_node.add_child(sprite)
	actors.add_child(root_node)
	sprites[use.entity_instance_id] = sprite
	roots[use.entity_instance_id] = root_node
	if use.collision != "none":
		var collision := CollisionShape2D.new()
		if use.collision == "tree_ground_circle":
			var shape := CircleShape2D.new()
			shape.radius = 36
			collision.shape = shape
			collision_records.append({"id": use.entity_instance_id, "kind": "circle", "position": root_node.position, "radius": 36.0})
		else:
			var shape := CapsuleShape2D.new()
			shape.radius = 13
			shape.height = 88
			collision.shape = shape
			collision.rotation = PI / 2
			collision_records.append({"id": use.entity_instance_id, "kind": "capsule", "position": root_node.position, "width": 88.0, "height": 26.0})
		root_node.add_child(collision)

func _build_fox(use: Dictionary) -> void:
	var result := manager.resources.resolve_entity(use.entity_instance_id, "idle")
	player = CharacterBody2D.new()
	player.set_script(_fox_actor_script())
	player.configure(manager.resources.metadata(result.asset_id), result.display_height)
	player.sprite.sprite_frames = result.resource
	player.position = Vector2(use.position[0], use.position[1])
	player.manual = true
	actors.add_child(player)
	player.name = "unchanged_m4b_fox_preview_actor"

func _build_boundaries() -> void:
	for blocker: Dictionary in layout.blockers:
		var body := StaticBody2D.new()
		body.name = blocker.id
		var shape := CollisionPolygon2D.new()
		var polygon := PackedVector2Array()
		for point: Array in blocker.points:
			polygon.append(Vector2(point[0], point[1]))
		shape.polygon = polygon
		body.add_child(shape)
		add_child(body)
		collision_records.append({"id": blocker.id, "kind": "forest_boundary", "polygon": shape.polygon})

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(layout.map_size[0])
	camera.limit_bottom = int(layout.map_size[1])
	player.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()

func _build_hud() -> void:
	add_child(hud)
	var title := Label.new()
	title.text = "洄 HUI · 溪畔林缘 / " + layout.title + " / C 开阔与幽深"
	title.position = Vector2(26, 17)
	title.add_theme_color_override("font_color", Color("314c4a"))
	title.add_theme_font_size_override("font_size", 21)
	hud.add_child(title)
	var hint := Label.new()
	hint.text = "WASD / 方向键：验证移动    Tab：另一构图    F1：碰撞轮廓    独立场景，不保存、不开放其他区域"
	hint.position = Vector2(26, 50)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("526457"))
	hud.add_child(hint)

func _build_debug() -> void:
	debug.z_index = 50
	debug.set_script(preload("res://scripts/ui/fox_world/collision_overlay.gd"))
	debug.records = collision_records
	debug.zones = layout.zones
	debug.visible = false
	add_child(debug)

func _configure_input() -> void:
	for item: Array in [["ui_left", KEY_A], ["ui_right", KEY_D], ["ui_up", KEY_W], ["ui_down", KEY_S]]:
		var event := InputEventKey.new()
		event.physical_keycode = item[1]
		InputMap.action_add_event(item[0], event)

func set_view(point: Vector2) -> void:
	player.position = point
	player.velocity = Vector2.ZERO
	camera.reset_smoothing()

func _process(delta: float) -> void:
	if not initialized:
		return
	elapsed += delta
	_sync_elapsed += delta
	if _sync_elapsed > .25:
		_sync_elapsed = 0
		manager.session.update_fox("creek", player.position, Vector2(player.direction, 0))
	for sprite: Sprite2D in _canopy:
		if not sprite.is_visible_in_tree():continue
		var body_center := player.global_position + Vector2(0, -36)
		var local_point := sprite.to_local(body_center) - sprite.offset
		var uv := local_point / sprite.texture.get_size()
		var behind: bool = player.position.y < sprite.get_parent().position.y - 8
		var in_canopy := Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv)
		sprite.material.set_shader_parameter("fox_uv", uv)
		sprite.material.set_shader_parameter("reveal", 1.0 if behind and in_canopy else 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			get_tree().change_scene_to_file("res://scenes/fox_world/creek_composition_" + ("b" if composition == "a" else "a") + ".tscn")
		if event.keycode == KEY_F1:
			debug.visible = not debug.visible

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		for action in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			Input.action_release(action)

func _fox_actor_script() -> Script:
	return ActorScript
