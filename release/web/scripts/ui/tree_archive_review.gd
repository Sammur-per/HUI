extends "res://scripts/ui/tree_redraw_review.gd"

func set_tree_candidate(index: int,height: float,layer: String) -> void:
	candidate_index=index
	tree_height=height
	var key: String=["a","b","c"][index]
	var image:=Image.load_from_file("res://asset_library/archived/fox_world/trees/"+key+"_v1/"+layer+".png")
	assert(image!=null and not image.is_empty())
	image.generate_mipmaps()
	actors[0].texture=ImageTexture.create_from_image(image)
	actors[0].texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	actors[0].offset=Vector2(-768,-1392)
	actors[0].position=POINTS[0]
	actors[0].scale=Vector2.ONE*height/1100.0
	info.text="HUI / hui.tree.ancient.%s.v1 / %.0fpx / ARCHIVED + ART PASSED / NO RUNTIME" % [key,height]
	queue_redraw()

func show_all_archived() -> void:
	actors[0].visible=false
	for i in range(3):
		var key: String=["a","b","c"][i]
		var source:=Image.load_from_file("res://asset_library/archived/fox_world/trees/"+key+"_v1/color.png")
		source.generate_mipmaps()
		var sprite:=Sprite2D.new()
		sprite.texture=ImageTexture.create_from_image(source)
		sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.centered=false
		sprite.offset=Vector2(-768,-1392)
		sprite.position=Vector2(170+i*270,350)
		sprite.scale=Vector2.ONE*160.0/1100.0
		add_child(sprite)
		var label:=Label.new()
		label.text="Tree "+key.to_upper()+" / 160px"
		label.position=Vector2(120+i*270,162)
		label.add_theme_color_override("font_color",Color("314c4a"))
		add_child(label)
	info.text="HUI / THREE INDEPENDENT ARCHIVED TREES / ALL RETAINED / NO RUNTIME"
