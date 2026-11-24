extends Control

var entry: Dictionary
var _texture: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := String(entry.get("cover", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		_texture = load(path)
	elif entry.get("id") == "fox":
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://assets/fox/fox_sheet.png")
		atlas.region = Rect2(0, 0, atlas.atlas.get_width() / 2.0, atlas.atlas.get_height() / 2.0)
		_texture = atlas
	resized.connect(queue_redraw)

func _draw() -> void:
	if _texture != null:
		var extent := _texture.get_size()
		var factor := minf(size.x / extent.x, size.y / extent.y) * 0.90
		draw_texture_rect(_texture, Rect2((size - extent * factor) / 2, extent * factor), false)
	else:
		# A restrained material sketch for an unavailable life, not a playable preview.
		var c := size * 0.5
		var h := minf(size.y * 0.34, size.x * 0.20)
		for i in 3:
			var shift := Vector2((i - 1) * h * 0.65, abs(i - 1) * h * 0.22)
			draw_colored_polygon(PackedVector2Array([c + shift + Vector2(0, -h), c + shift + Vector2(h * 0.6, h * 0.3), c + shift + Vector2(0, h * 0.65), c + shift + Vector2(-h * 0.45, h * 0.15)]), WorldCatalog.theme_of(entry).darkened(i * 0.08))
