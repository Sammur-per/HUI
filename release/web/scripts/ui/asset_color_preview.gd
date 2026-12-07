extends Control
## Development-only M3 preview; no SaveService / WorldState calls.

const IDS := ["hui.fox.idle.v1", "hui.tree.ancient.v1", "hui.flower.white.v1", "hui.rock.large.v1", "hui.stream.tile.v1"]
const STAGES := [0.0, 0.22, 0.60, 1.0]
const HEADINGS := ["Line candidate", "Trail / 22%", "Perception / 60%", "Knowledge / 100%"]

func read_texture(path: String) -> ImageTexture:
	var image := Image.load_from_file(path)
	assert(image != null and not image.is_empty(), "Missing candidate " + path)
	return ImageTexture.create_from_image(image)

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("f1e6ce")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	for column in range(4):
		var heading := Label.new()
		heading.text = HEADINGS[column]
		heading.position = Vector2(50 + column * 306, 12)
		heading.add_theme_color_override("font_color", Color("314c4a"))
		add_child(heading)
	for row in range(IDS.size()):
		var base: String = "res://asset_library/processed/" + IDS[row] + "/"
		var color := read_texture(base + "color.png")
		var line := read_texture(base + "line.png")
		var mask := read_texture(base + "mask.png")
		for column in range(4):
			var sprite := Sprite2D.new()
			sprite.texture = color
			sprite.position = Vector2(180 + column * 306, 98 + row * 128)
			sprite.scale = Vector2(0.54, 0.54)
			var shader_material := ShaderMaterial.new()
			shader_material.shader = load("res://scripts/ui/asset_progressive.gdshader")
			shader_material.set_shader_parameter("line_texture", line)
			shader_material.set_shader_parameter("mask_texture", mask)
			shader_material.set_shader_parameter("color_strength", STAGES[column])
			sprite.material = shader_material
			add_child(sprite)
	var note := Label.new()
	note.text = "M3 TECHNICAL CANDIDATES | SAME GEOMETRY / PIVOT | NOT AI-ENABLED | ART REVIEW REQUIRED"
	note.position = Vector2(45, 691)
	note.add_theme_color_override("font_color", Color("314c4a"))
	add_child(note)
	print("ASSET_COLOR_PREVIEW_READY rows=5 stages=4")
