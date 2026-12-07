class_name HareVisual
extends Node2D

var sprite := Sprite2D.new()
var settings: Dictionary
var elapsed := 0.0
var alert := false
var _focused := true

func configure(tuning: Dictionary) -> void:
	settings = tuning
	sprite.texture = load("res://assets/hare/hare_sheet_candidate_v1.png")
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.scale = Vector2.ONE * settings.hare_height / (sprite.texture.get_height() / 2.0)
	sprite.position.y = -settings.hare_height * 0.39
	add_child(sprite)

func _process(delta: float) -> void:
	if settings.is_empty() or not visible or not _focused:
		return
	elapsed += delta
	var cycle: float = fposmod(elapsed, settings.hare_alert_interval + settings.hare_alert_seconds)
	alert = cycle >= settings.hare_alert_interval
	if alert:
		sprite.frame = 2
	elif cycle < 0.8 and elapsed > settings.hare_alert_interval:
		sprite.frame = 3
	else:
		sprite.frame = int(elapsed / settings.ear_cycle_seconds) % 2
	# Ears swivel through the painted key poses; the body stays still when alert.
	sprite.rotation = 0 if alert else sin(elapsed * 2) * 0.008
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 17, Color(Color("#314c4a"), 0.12))

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true
