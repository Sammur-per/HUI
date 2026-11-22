class_name SquirrelVisual
extends Node2D

var mode := "dig"
var _sprite := Sprite2D.new()
var _settings: Dictionary
var _elapsed := 0.0
var _soil := Vector2.ZERO
var _rustle: Array[Vector2] = []
var _focused := true

func configure(settings: Dictionary, soil_position: Vector2, rustle_points: Array) -> void:
	_settings = settings
	_soil = soil_position - position
	for point in rustle_points:
		_rustle.append(Vector2(point[0], point[1]) - position)
	_sprite.texture = load("res://assets/squirrel/squirrel_sheet.png")
	_sprite.hframes = 2
	_sprite.vframes = 2
	_sprite.scale = Vector2.ONE * settings.squirrel_height / (_sprite.texture.get_height() / 2.0)
	_sprite.position.y = -settings.squirrel_height * 0.38
	add_child(_sprite)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true

func _process(delta: float) -> void:
	if _settings.is_empty() or not _focused or not visible:
		return
	_elapsed += delta
	var phase: float = _elapsed * TAU / _settings.dig_cycle_seconds
	_sprite.frame = (0 if sin(phase) > 0 else 1) if mode == "dig" else (2 if mode == "smooth_soil" else 3)
	_sprite.position.y = -_settings.squirrel_height * 0.38 + sin(phase) * (1.3 if mode == "dig" else 0.35)
	_sprite.rotation = sin(phase) * (0.025 if mode == "dig" else 0.008)
	queue_redraw()

func _draw() -> void:
	if _settings.is_empty():
		return
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 15, Color(Color("#314c4a"), 0.12))
	draw_set_transform(Vector2.ZERO)
	if mode == "dig":
		for index in int(_settings.soil_particles):
			var life := fposmod(_elapsed / _settings.dig_cycle_seconds + index * 0.37, 1)
			var point := _soil + Vector2(sin(index * 8.3) * life * 25, -sin(life * PI) * 13)
			draw_circle(point, 1.2, Color(Color("#8e795f"), sin(life * PI) * 0.55))
		for center in _rustle:
			for index in int(_settings.rustle_leaves_per_patch):
				var point := center + Vector2(sin(index * 9.7) * 25, cos(index * 7.3) * 12)
				var angle := sin(_elapsed * 3 + index) * 0.35
				point.y += sin(_elapsed * 3 + index) * _settings.rustle_amplitude
				draw_line(point, point + Vector2(7, 2).rotated(angle), Color("#a68c59"), 1.5, true)
