extends "res://scripts/ui/asset_color_preview.gd"

func read_texture(path: String) -> ImageTexture:
	return super.read_texture(path.replace("processed/", "processed/m4a/"))

func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is Label and child.text.begins_with("M3 TECHNICAL"):
			child.text = "M4-A REVIEW | SIMPLIFIED LINES | ALL CANDIDATES PENDING | NO RUNTIME PROMOTION"
