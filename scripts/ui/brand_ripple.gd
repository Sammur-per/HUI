extends Control

# Render the user's own irregular elliptical motif; never substitute circular arcs.
const REFERENCE := preload("res://assets/ui/brand/ripple.png")
var ritual := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var center := size * (Vector2(0.5, 0.29) if ritual else Vector2(0.5, 0.5))
	var width := minf(size.x * 0.66, size.y * (0.82 if ritual else 1.2))
	var height := width * 0.65
	var extent := REFERENCE.get_size()
	var factor := minf(width / extent.x, height / extent.y)
	draw_texture_rect(REFERENCE, Rect2(center - extent * factor / 2, extent * factor), false)
