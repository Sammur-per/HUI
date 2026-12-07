class_name B2ForestGround
extends R2ForestGround
var bank_mask:Image
var field_uploads:=0
var field_load_usec:=0
func load_cache()->bool:
	manifest=FoxWorldContracts.read_json(CACHE_ROOT+"cache_manifest.json")
	recipe=FoxWorldContracts.read_json(CACHE_ROOT+"ground_recipe.json")
	if not validate_recipe(recipe,manifest).is_empty():return false
	var layout_text:=FileAccess.get_file_as_string("res://data/fox_world_m5/b1r/layout.json").replace("\r\n","\n")
	if layout_text.sha256_text()!=manifest.base_layout_lf_sha256:return false
	for name:String in ["motif_color.png","motif_line.png","biome_mask.png"]:
		var path:=CACHE_ROOT+"cache/"+name
		# APK staging owns exact-byte .bin copies of these same three caches. No hash bypass.
		if not FileAccess.file_exists(path):path="res://data/fox_world_m5/b2r1/packed_cache/"+name+".bin"
		var bytes:=FileAccess.get_file_as_bytes(path)
		var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(bytes)
		if hash.finish().hex_encode()!=manifest.cache_files[name]:push_error("B2 cache source/hash mismatch "+name);return false
		var image:=Image.new()
		if image.load_png_from_buffer(bytes)!=OK:return false
		if name=="biome_mask.png":bank_mask=image
		else:image.generate_mipmaps()
		textures[name]=ImageTexture.create_from_image(image)
	progress_image=Image.create(640,360,false,Image.FORMAT_RGBA8);progress_image.fill(Color(0,0,0,0))
	progress_texture=ImageTexture.create_from_image(progress_image)
	return true
func activate_v3()->void:
	base_material.shader=preload("res://scripts/ui/fox_world/b2r1/soil.gdshader")
	shared_material.shader=preload("res://scripts/ui/fox_world/b2r1/motifs.gdshader")
	for material:ShaderMaterial in [base_material,shared_material]:
		material.set_shader_parameter("biome_texture",textures["biome_mask.png"])
		material.set_shader_parameter("progress_texture",progress_texture)
	shared_material.set_shader_parameter("color_atlas",textures["motif_color.png"])
	shared_material.set_shader_parameter("line_atlas",textures["motif_line.png"])
func paint_cell(cell:Dictionary)->void:
	var point:=Vector2(cell.position[0],cell.position[1])
	var center:=Vector2i(point/4)
	for y in range(maxi(0,center.y-4),mini(360,center.y+5)):
		for x in range(maxi(0,center.x-4),mini(640,center.x+5)):
			var world:=Vector2(x*4+2,y*4+2)
			if bank_mask.get_pixel(x,y).a>.3:continue
			var falloff:=clampf(1-(world-point).length()/17.0,0,1)
			var breakup:=smoothstep(.35,.67,.5+.32*sin(world.x*.055+world.y*.023)+.2*sin(world.x*.117-world.y*.071))
			var strength:=falloff*breakup
			if strength>progress_image.get_pixel(x,y).r:progress_image.set_pixel(x,y,Color(strength,0,0,0));progress_dirty=true
func restore_cells(cells:Array)->void:
	var start:=Time.get_ticks_usec()
	progress_image.fill(Color(0,0,0,0))
	for cell:Dictionary in cells:paint_cell(cell)
	progress_texture.update(progress_image);progress_dirty=false;field_uploads+=1
	field_load_usec=Time.get_ticks_usec()-start
func track_position(_point:Vector2,_moving:bool)->void:pass # B2 session owns real samples; never invokes R2 demo footprints.
