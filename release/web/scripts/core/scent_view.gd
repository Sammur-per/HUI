class_name ScentView
extends Node2D

var active := false
var cooldown := 0.0
var player: Node2D
var act := 1
var source_enabled: Dictionary = {}
var trace_distances: Dictionary = {}
var source_ranges: Dictionary = {}
var source_strengths: Dictionary = {}
var _settings: Dictionary
var _sources: Array
var _remaining := 0.0
var _elapsed := 0.0
var _particles := PackedVector2Array()
var _focused := true

func configure(settings: Dictionary, sources: Array, actor: Node2D) -> void:
	_settings = settings
	_sources = sources
	for source in _sources:
		source.acts = source.acts.map(func(value: Variant) -> int: return int(value))
	player = actor
	_particles.resize(int(settings.max_particles))

func activate() -> bool:
	if active or cooldown > 0:
		return false
	active = true
	_remaining = _settings.duration_seconds
	queue_redraw()
	return true

func reset() -> void:
	active = false
	cooldown = 0
	_remaining = 0
	queue_redraw()

func source_visible(source_id: String) -> bool:
	for source in _sources:
		if source.source_id != source_id:
			continue
		if not act in source.acts or not source_enabled.get(source_id, false):
			return false
		if source_ranges.has(source_id):
			var origin := Vector2(source.path[0][0], source.path[0][1])
			if origin.distance_to(player.position) > source_ranges[source_id]:
				return false
		return true
	return false

func has_visible_source() -> bool:
	for source in _sources:
		if source_visible(source.source_id):
			return true
	return false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true

func _process(delta: float) -> void:
	if _settings.is_empty() or not _focused:
		return
	_elapsed += delta
	if active:
		_remaining = maxf(0, _remaining - delta)
		if _remaining == 0:
			active = false
			cooldown = _settings.cooldown_seconds
		queue_redraw()
	else:
		cooldown = maxf(0, cooldown - delta)

func _draw() -> void:
	if not active or not is_instance_valid(player):
		return
	var fade := minf(1, _remaining / _settings.fade_seconds)
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var viewport := get_viewport_rect().size
	var corners := PackedVector2Array([inverse * Vector2.ZERO, inverse * Vector2(viewport.x, 0), inverse * viewport, inverse * Vector2(0, viewport.y)])
	draw_colored_polygon(corners, Color(Color("#435850"), _settings.darken_strength * fade))
	var allocated := 0
	for source in _sources:
		if not source_visible(source.source_id):
			continue
		var path: Array = source.path.duplicate()
		if trace_distances.has(source.source_id):
			path = _trace(path, trace_distances[source.source_id])
		else:
			path = _to_player(path)
		var length := Act1Data.path_length(path)
		if length < 1:
			continue
		var vertices := PackedVector2Array()
		for point in path:
			vertices.append(Vector2(point[0], point[1]))
		var color := Color(source.color)
		var strength: float = source_strengths.get(source.source_id, 1.0)
		draw_polyline(vertices, Color(color, 0.14 * fade * strength), source.width, true)
		var count := mini(int(_particles.size() / 2), _particles.size() - allocated)
		if count == 0:
			break
		for index in count:
			var distance := fposmod(_elapsed * _settings.flow_speed + index * length / count, length)
			var point := Act1Data.path_point(path, distance)
			var behind := Act1Data.path_point(path, maxf(0, distance - 20))
			var side := (point - behind).normalized().orthogonal() * sin(_elapsed * 1.5 + index) * 5
			_particles[allocated] = point + side
			allocated += 1
			var alpha := 0.55 * fade * strength * sin(PI * distance / length)
			draw_line(behind + side, point + side, Color(color, alpha), source.width, true)
			draw_circle(point + side, source.width * 0.65, Color(color, alpha * 0.8))

func _to_player(path: Array) -> Array:
	var closest := INF
	var chosen := 1
	var projection := Vector2.ZERO
	for index in range(1, path.size()):
		var start := Vector2(path[index - 1][0], path[index - 1][1])
		var end := Vector2(path[index][0], path[index][1])
		var point := Geometry2D.get_closest_point_to_segment(player.position, start, end)
		var distance := point.distance_squared_to(player.position)
		if distance < closest:
			closest = distance
			chosen = index
			projection = point
	var result := path.slice(0, chosen)
	result.append([projection.x, projection.y])
	result.append([player.position.x, player.position.y])
	return result

func _trace(path: Array, distance: float) -> Array:
	var result: Array = [path[0]]
	var left := distance
	for index in range(1, path.size()):
		var start := Vector2(path[index - 1][0], path[index - 1][1])
		var end := Vector2(path[index][0], path[index][1])
		var length := start.distance_to(end)
		if left < length:
			var point := start.lerp(end, left / length)
			result.append([point.x, point.y])
			return result
		result.append(path[index])
		left -= length
	return result
