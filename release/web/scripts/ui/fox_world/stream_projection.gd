class_name CreekStreamProjection
extends Node2D
## One unchanged R3 viewport, one continuous UV mesh. No tiling or shader rewrite.
const SEGMENTS := 96
const ROWS := 16
var source: ColorRect
var source_viewport: SubViewport
var surface: MeshInstance2D
var phase := 0.0
var touch_age := -1.0
var scripted_clock := false
var cross_scale := 300.0
var centers: PackedVector2Array = []
var normals: PackedVector2Array = []
var mesh_uv_range := Rect2(Vector2.ZERO, Vector2.ONE)

func configure(r3_source: ColorRect, points: Array, scale_across: float) -> void:
	source = r3_source
	cross_scale = scale_across
	var curve := Curve2D.new()
	curve.bake_interval = 6.0
	for i in points.size():
		var p := Vector2(points[i][0], points[i][1])
		var previous := Vector2(points[maxi(i - 1, 0)][0], points[maxi(i - 1, 0)][1])
		var next := Vector2(points[mini(i + 1, points.size() - 1)][0], points[mini(i + 1, points.size() - 1)][1])
		var tangent := (next - previous) * 0.16
		curve.add_point(p, -tangent, tangent)
	var length := curve.get_baked_length()
	for i in range(SEGMENTS + 1):
		var d := float(i) / SEGMENTS * length
		var p := curve.sample_baked(d, true)
		var tangent := (curve.sample_baked(minf(d + 2.0, length), true) - curve.sample_baked(maxf(d - 2.0, 0.0), true)).normalized()
		centers.append(p)
		normals.append(Vector2(-tangent.y, tangent.x))
	source_viewport = SubViewport.new()
	source_viewport.name = "r3_original_430x300"
	source_viewport.size = Vector2i(430, 300)
	source_viewport.transparent_bg = true
	source_viewport.world_2d = World2D.new()
	source_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(source_viewport)
	source.position = Vector2.ZERO
	source.mouse_filter = Control.MOUSE_FILTER_IGNORE
	source_viewport.add_child(source)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(SEGMENTS + 1):
		var u := float(i) / SEGMENTS
		for j in range(ROWS + 1):
			var v := float(j) / ROWS
			var p := uv_to_world(Vector2(u, v))
			vertices.append(Vector3(p.x, p.y, 0))
			uvs.append(Vector2(u, v))
	for i in range(SEGMENTS):
		for j in range(ROWS):
			var a := i * (ROWS + 1) + j
			var b := a + ROWS + 1
			indices.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	surface = MeshInstance2D.new()
	surface.mesh = mesh
	surface.texture = source_viewport.get_texture()
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/fox_world/viewport_composite.gdshader")
	surface.material = material
	add_child(surface)

static func bank_profile(u: float) -> Vector2:
	return Vector2(0.50 + 0.10 * sin(u * TAU) + 0.04 * sin(u * TAU * 2.0 + 0.3), 0.23 + 0.02 * sin(u * TAU))

static func contains_uv(uv: Vector2) -> bool:
	if uv.x < 0 or uv.x > 1 or uv.y < 0 or uv.y > 1:
		return false
	var bank := bank_profile(uv.x)
	return 1.0 - smoothstep(bank.y - 0.015, bank.y + 0.014, absf(uv.y - bank.x)) > 0.5

func center(u: float) -> Vector2:
	var f := clampf(u, 0, 1) * SEGMENTS
	var index := mini(int(f), SEGMENTS - 1)
	return centers[index].lerp(centers[index + 1], f - index)

func normal(u: float) -> Vector2:
	var f := clampf(u, 0, 1) * SEGMENTS
	var index := mini(int(f), SEGMENTS - 1)
	return normals[index].lerp(normals[index + 1], f - index).normalized()

func uv_to_world(uv: Vector2) -> Vector2:
	return center(uv.x) + normal(uv.x) * (uv.y - bank_profile(uv.x).x) * cross_scale

func world_to_uv(point: Vector2) -> Vector2:
	var best := INF
	var parameter := 0.0
	for i in range(SEGMENTS):
		var a := centers[i]
		var d := centers[i + 1] - a
		var t := clampf((point - a).dot(d) / maxf(d.length_squared(), 0.0001), 0, 1)
		var distance := point.distance_squared_to(a + d * t)
		if distance < best:
			best = distance
			parameter = (float(i) + t) / SEGMENTS
	var v := bank_profile(parameter).x + (point - center(parameter)).dot(normal(parameter)) / cross_scale
	return Vector2(parameter, v)

func water_contains(point: Vector2) -> bool:
	return contains_uv(world_to_uv(point))

func collision_polygon() -> PackedVector2Array:
	var polygon := PackedVector2Array()
	# alpha=0.5 lies midway between the exact original smoothstep thresholds.
	for i in range(SEGMENTS + 1):
		var u := float(i) / SEGMENTS
		var bank := bank_profile(u)
		polygon.append(uv_to_world(Vector2(u, bank.x - bank.y + 0.0005)))
	for i in range(SEGMENTS, -1, -1):
		var u := float(i) / SEGMENTS
		var bank := bank_profile(u)
		polygon.append(uv_to_world(Vector2(u, bank.x + bank.y - 0.0005)))
	return polygon

func touch_world(point: Vector2) -> bool:
	var uv := world_to_uv(point)
	if not contains_uv(uv):
		return false
	source.material.set_shader_parameter("touch_uv", uv)
	touch_age = 0.0
	return true

func _process(delta: float) -> void:
	if source == null:
		return
	if not scripted_clock:
		phase += delta * 0.45
	if touch_age >= 0:
		touch_age += delta
	source.material.set_shader_parameter("phase", phase)
	source.material.set_shader_parameter("touch_age", touch_age)
