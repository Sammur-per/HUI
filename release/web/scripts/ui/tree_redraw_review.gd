extends "res://scripts/ui/asset_review_r2.gd"
## This fixture adds candidates only; approved stream/old assets are read-only.
var candidate_index := 0
var tree_height := 160.0

func _ready() -> void:
	super._ready()
	set_tree_candidate(0,160.0,"color")

func set_tree_candidate(index: int,height: float,layer: String) -> void:
	candidate_index=index
	tree_height=height
	var key: String=["a","b","c"][index]
	var path: String="res://asset_library/processed/tree_redraw_v1/"+key+"/"+layer+".png"
	var image:=Image.load_from_file(path)
	assert(image!=null and not image.is_empty())
	image.generate_mipmaps()
	actors[0].texture=ImageTexture.create_from_image(image)
	actors[0].texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	actors[0].offset=Vector2(-768,-1392)
	actors[0].position=POINTS[0]
	actors[0].scale=Vector2.ONE*height/1100.0
	info.text="HUI / TREE %s / %.0f logical px / %s / PENDING CHOICE" % [key.to_upper(),height,layer]
	queue_redraw()

func set_tree_background(bg: int) -> void:
	background_color=backgrounds[bg]
	info.add_theme_color_override("font_color",Color("f1e6ce") if bg==2 else Color("314c4a"))
	queue_redraw()
