class_name R2ForestGround
extends RArtEcologyGround
## Five cached static batches and one bounded movement-trace batch; no new world entities.
const CACHE_ROOT := "res://data/fox_world_m5/r2/"
var recipe: Dictionary = {}
var manifest: Dictionary = {}
var textures: Dictionary = {}
var batches: Dictionary = {}
var trace_batch := MeshInstance2D.new()
var shared_material: ShaderMaterial
var base_material: ShaderMaterial
var progress_image: Image
var progress_texture: ImageTexture
var ground_stage := 3
var review_full := true
var focus_world := Vector2(1190,880)
var traces: Array[Dictionary] = []
var trace_events: Array[Dictionary] = []
var last_position := Vector2.ZERO
var has_position := false
var distance_residual := 0.0
var foot_side := 1.0
var progress_dirty := false
var upload_elapsed := 0.0
var trace_revision := 0
var metrics := {"static_quads":0,"static_batches":5,"progress_uploads":0,"trace_rebuilds":0,"trace_build_max_usec":0,"upload_max_usec":0,"rejected_teleports":0,"native_motif_textures":2}

func load_cache() -> bool:
	manifest=FoxWorldContracts.read_json(CACHE_ROOT+"cache_manifest.json")
	recipe=FoxWorldContracts.read_json(CACHE_ROOT+"ground_recipe.json")
	var validation:=validate_recipe(recipe,manifest)
	if not validation.is_empty():
		push_error("R2 recipe rejected: "+str(validation))
		return false
	var layout_text := FileAccess.get_file_as_string("res://data/fox_world_m5/b1r/layout.json").replace("\r\n","\n")
	if manifest.get("base_layout_lf_sha256")!=layout_text.sha256_text():
		push_error("R2 cache does not match frozen R layout")
		return false
	for name: String in ["motif_color.png","motif_line.png","biome_mask.png"]:
		var path := CACHE_ROOT+"cache/"+name
		if FileAccess.get_sha256(path)!=manifest.get("cache_files",{}).get(name):
			push_error("R2 generated cache hash mismatch "+name)
			return false
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
			push_error("R2 cache PNG cannot decode "+name)
			return false
		if name!="biome_mask.png":image.generate_mipmaps()
		textures[name]=ImageTexture.create_from_image(image)
	progress_image=Image.create(128,72,false,Image.FORMAT_RGBA8)
	progress_image.fill(Color(0,0,0,0))
	progress_texture=ImageTexture.create_from_image(progress_image)
	return true

static func validate_recipe(data:Dictionary,meta:Dictionary)->Array[String]:
	var errors:Array[String]=[]
	if data.get("schema_version")!=1 or data.get("runtime_promotion",true) or data.get("ai_callable",true) or not data.get("new_global_asset_ids",["invalid"]).is_empty():errors.append("scope/version")
	if data.get("max_footprints",0)!=160 or data.get("step_distance",0)!=28:errors.append("trace budget")
	var scope:=FoxWorldContracts.read_json("res://data/fox_world_m5/b1r/sample_scope.json")
	var allowed:Dictionary={}
	for item:Dictionary in scope.assets:allowed[item.asset_id]=item.asset_sha256
	if data.get("source_usage",[]).size()!=6 or data.get("source_usage")!=meta.get("source_usage"):errors.append("source ledger")
	for item:Dictionary in data.get("source_usage",[]):
		if not allowed.has(item.get("asset_id")) or allowed.get(item.get("asset_id"))!=item.get("runtime_sha256") or item.get("ai_callable",true):errors.append("unapproved source")
	var kinds:Array=data.get("region_kinds",[])
	if kinds!=["root","rock","river","clearing","edge"] or data.get("batches",{}).size()!=5:errors.append("region batches")
	var glyphs:Array=data.get("glyphs",[])
	if glyphs.size()!=12:errors.append("glyph budget")
	var count:=0
	for kind:String in data.get("batches",{}):
		for item:Dictionary in data.batches[kind]:
			count+=1
			if item.get("glyph",-1)<0 or item.get("glyph",99)>=glyphs.size():errors.append("invalid glyph")
			if item.get("position",[]).size()!=2:errors.append("position")
			if item.get("minimum_stage",0)<1 or item.get("minimum_stage",99)>3:errors.append("stage")
	if count>1500:errors.append("quad budget")
	return errors

func bind_base(paper: ColorRect) -> void:
	base_material=ShaderMaterial.new()
	base_material.shader=preload("res://scripts/ui/fox_world/r2/soil.gdshader")
	base_material.set_shader_parameter("biome_texture",textures["biome_mask.png"])
	base_material.set_shader_parameter("progress_texture",progress_texture)
	paper.material=base_material

func configure(data: Dictionary,stream: CreekStreamProjection) -> void:
	layout=data
	water=stream
	shared_material=ShaderMaterial.new()
	shared_material.shader=preload("res://scripts/ui/fox_world/r2/motifs.gdshader")
	shared_material.set_shader_parameter("color_atlas",textures["motif_color.png"])
	shared_material.set_shader_parameter("line_atlas",textures["motif_line.png"])
	shared_material.set_shader_parameter("biome_texture",textures["biome_mask.png"])
	shared_material.set_shader_parameter("progress_texture",progress_texture)
	for kind: String in recipe.batches:
		var batch := MeshInstance2D.new()
		batch.name="cached_ground_"+kind
		batch.mesh=make_mesh(recipe.batches[kind])
		batch.material=shared_material
		add_child(batch)
		batches[kind]=batch
		metrics.static_quads+=recipe.batches[kind].size()
	trace_batch.name="bounded_actual_movement_traces"
	trace_batch.material=shared_material
	trace_batch.z_index=1
	add_child(trace_batch)
	set_stage(ground_stage,review_full,focus_world)

func _draw() -> void:
	pass # No inherited per-redraw world scatter; cached meshes own all marks.

func make_mesh(items: Array) -> ArrayMesh:
	var positions := PackedVector3Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for item: Dictionary in items:
		var glyph: Dictionary=recipe.glyphs[int(item.glyph)]
		var size := Vector2(glyph.size[0],glyph.size[1])*float(item.get("scale",1))
		if item.has("scale_xy"):size*=Vector2(item.scale_xy[0],item.scale_xy[1])
		var position := Vector2(item.position[0],item.position[1])
		var angle: float=item.get("rotation",0)
		var rect: Array=glyph.uv
		var base:=positions.size()
		var corners: Array[Vector2]=[Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]
		for corner: Vector2 in corners:
			var point:=position+(corner*size).rotated(angle)
			positions.append(Vector3(point.x,point.y,0))
			uv.append(Vector2(rect[0],rect[1])+(corner+Vector2(.5,.5))*Vector2(rect[2],rect[3]))
			colors.append(Color(float(item.get("minimum_stage",1))/3.0,0,0,float(item.get("opacity",.5))))
		indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions;arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	if not items.is_empty():mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func set_stage(stage: int,full: bool,focus: Vector2) -> void:
	ground_stage=clampi(stage,0,3);review_full=full;focus_world=focus
	for material: ShaderMaterial in [base_material,shared_material]:
		if material!=null:
			material.set_shader_parameter("ground_stage",ground_stage)
			material.set_shader_parameter("review_full",review_full)
			material.set_shader_parameter("focus_world",focus_world)

func reveal_step(position: Vector2) -> void:
	var cell:=Vector2i(position/20)
	for y in range(maxi(0,cell.y-3),mini(72,cell.y+4)):
		for x in range(maxi(0,cell.x-3),mini(128,cell.x+4)):
			var strength:=clampf(1.0-(Vector2(x*20+10,y*20+10)-position).length()/70,0,1)
			if strength>progress_image.get_pixel(x,y).r:
				progress_image.set_pixel(x,y,Color(strength,0,0,1));progress_dirty=true

func trace_weight(position: Vector2) -> float:
	var cell:=Vector2i(position/20)
	return progress_image.get_pixel(clampi(cell.x,0,127),clampi(cell.y,0,71)).r

func track_position(position: Vector2,moving: bool) -> void:
	if not has_position:
		last_position=position;has_position=true;return
	var previous:=last_position
	last_position=position
	var segment:=position-previous
	var length:=segment.length()
	if length>50:
		distance_residual=0;metrics.rejected_teleports+=1;return
	if not moving or length<.001:
		return
	var direction:=segment/length
	var revision_before:=trace_revision
	var cursor:=float(recipe.step_distance)-distance_residual
	while cursor<=length:
		var foot:=previous+direction*cursor+Vector2(-direction.y,direction.x)*3.5*foot_side
		if not water.water_contains(foot):
			var item: Dictionary={"glyph":recipe.footprint_glyph,"position":[foot.x,foot.y],"rotation":direction.angle()+PI/2,"scale":.85,"opacity":.36,"minimum_stage":1}
			traces.append(item)
			if traces.size()>int(recipe.max_footprints):traces.pop_front()
			trace_events.append({"position":item.position,"segment_a":[previous.x,previous.y],"segment_b":[position.x,position.y],"direction":[direction.x,direction.y],"foot_side":foot_side,"basis":"actual accepted movement distance, not authored paw-contact detection"})
			if trace_events.size()>512:trace_events.pop_front()
			reveal_step(foot);trace_revision+=1;foot_side=-foot_side
		cursor+=float(recipe.step_distance)
	distance_residual=fmod(distance_residual+length,float(recipe.step_distance))
	if trace_revision!=revision_before:
		var start:=Time.get_ticks_usec()
		trace_batch.mesh=make_mesh(traces)
		metrics.trace_rebuilds+=1
		metrics.trace_build_max_usec=maxi(metrics.trace_build_max_usec,Time.get_ticks_usec()-start)

func _process(delta: float) -> void:
	upload_elapsed+=delta
	if progress_dirty and upload_elapsed>.125:
		var start:=Time.get_ticks_usec()
		progress_texture.update(progress_image)
		metrics.upload_max_usec=maxi(metrics.upload_max_usec,Time.get_ticks_usec()-start)
		metrics.progress_uploads+=1
		progress_dirty=false;upload_elapsed=0
