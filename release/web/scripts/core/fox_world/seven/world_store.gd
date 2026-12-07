extends RefCounted
const REGIONS = preload("res://data/fox_world_m5/regions.json")
const ATLAS = preload("res://data/fox_world_m5/c1/routes.json")
const ROOT := "user://fox_world_seven"
var directory:=ROOT
var generation:=0
var head_hash:=""
var protected_slot:=false
var fault_after_files:=-1

static func region(p:Vector2)->String:
	var triangle:=PackedVector2Array()
	for pair in ATLAS.data.grove_pass_triangle:triangle.append(Vector2(pair[0],pair[1]))
	if Geometry2D.is_point_in_polygon(p,triangle):return "ancient_grove"
	for item in REGIONS.data.regions:
		var b:Array=item.bounds
		if Rect2(b[0],b[1],b[2],b[3]).has_point(p):return item.region_id
	# The final panorama extends the glade into the previously unused southwest.
	if Rect2(-5120,0,2560,1440).has_point(p):return "flower_glade"
	return ""

func generations()->Array[int]:
	var ids:Array[int]=[]
	if DirAccess.dir_exists_absolute(directory):
		for name in DirAccess.get_directories_at(directory):
			if name.begins_with("gen_") and name.substr(4).is_valid_int():
				ids.append(int(name.substr(4)))
	ids.sort()
	ids.reverse()
	return ids

func load_world(contracts:B2ExplorationContracts)->Dictionary:
	var ids:=generations()
	for id in ids:
		var state:=inspect(directory+"/gen_"+str(id),contracts,id)
		if state.has("future"):
			protected_slot=true
			return {}
		if not state.is_empty():
			generation=id
			head_hash=FileAccess.get_sha256(directory+"/gen_"+str(id)+"/index.json")
			return state
		protected_slot=true
	return {}

func inspect(path:String,contracts:B2ExplorationContracts,id:int)->Dictionary:
	var index:Variant=JSON.parse_string(FileAccess.get_file_as_string(path+"/index.json"))
	if not index is Dictionary:return {}
	if typeof(index.get("version")) not in [TYPE_INT,TYPE_FLOAT]:return {}
	if index.version>4:return {"future":true}
	if index.get("version")!=4 or index.get("generation")!=id or not index.get("files") is Dictionary:return {}
	var names:Array=["world","creek_v3"]
	names.append_array(ATLAS.data.anchors.keys())
	if index.files.size()!=names.size():return {}
	var parts:Dictionary={}
	for key:String in names:
		var file:=path+"/"+key+".bin"
		var reader:=FileAccess.open(file,FileAccess.READ)
		if reader==null or reader.get_length()>16777216 or FileAccess.get_sha256(file)!=index.files.get(key):return {}
		reader.close()
		parts[key]=bytes_to_var(FileAccess.get_file_as_bytes(file))
	return validate_parts(parts,contracts)

func validate_parts(parts:Dictionary,contracts:B2ExplorationContracts)->Dictionary:
	var names:Array=["world","creek_v3"]
	names.append_array(ATLAS.data.anchors.keys())
	if parts.size()!=names.size():return {}
	for key in names:
		if not parts.has(key):return {}
	if not parts.creek_v3 is Dictionary or not contracts.validate_session(parts.creek_v3).is_empty():return {}
	var w:Variant=parts.world
	if not w is Dictionary or not w.get("position") is Vector2 or not w.position.is_finite():return {}
	if region(w.position)!=w.get("region_id") or not w.get("direction") in [-1,1] or w.get("awakened")!=true:return {}
	if not w.get("visits") is Array or not w.region_id in w.visits:return {}
	var visited:Dictionary={}
	for place in w.visits:
		if not ATLAS.data.anchors.has(place) or visited.has(place):return {}
		visited[place]=true
	if not valid_events(w.get("region_events"),visited,parts.creek_v3.world_time.elapsed_seconds):return {}
	var orders:Dictionary={}
	for place in ATLAS.data.anchors:
		if not parts[place] is Array:return {}
		var previous:=-1
		for sample in parts[place]:
			if not sample is Array or sample.size()!=2 or not sample[0] is int or not sample[1] is Vector2:return {}
			if sample[0]<=previous or orders.has(sample[0]) or region(sample[1])!=place or not visited.has(place):return {}
			if not sample[1].is_finite():return {}
			previous=sample[0]
			orders[previous]=sample[1]
	for n in orders.size():
		if not orders.has(n):return {}
		if n>0 and Vector2(orders[n]).distance_to(orders[n-1])>48.:return {}
	return parts

func commit(parts:Dictionary,contracts:B2ExplorationContracts)->bool:
	var ids:=generations()
	if protected_slot or (not ids.is_empty() and ids[0]!=generation):return false
	if generation>0:
		var head:=directory+"/gen_"+str(generation)
		if FileAccess.get_sha256(head+"/index.json")!=head_hash or inspect(head,contracts,generation).is_empty():
			protected_slot=true
			return false
	var next:=generation+1
	var staging:=directory+"/pending_%s"%Crypto.new().generate_random_bytes(12).hex_encode()
	if DirAccess.make_dir_recursive_absolute(staging)!=OK:return false
	var hashes:Dictionary={}
	for key in parts:
		if key not in ["world","creek_v3"] and not ATLAS.data.anchors.has(key):return false
		if hashes.size()==fault_after_files:return false
		var path:=staging+"/"+str(key)+".bin"
		var f:=FileAccess.open(path,FileAccess.WRITE)
		if not f or not f.store_buffer(var_to_bytes(parts[key])):return false
		f.close()
		hashes[key]=FileAccess.get_sha256(path)
	var index:=FileAccess.open(staging+"/index.json",FileAccess.WRITE)
	if not index or not index.store_string(JSON.stringify({"version":4,"generation":next,"files":hashes})):return false
	index.close()
	if inspect(staging,contracts,next)!=parts:return false
	if DirAccess.rename_absolute(staging,directory+"/gen_"+str(next))!=OK:return false
	generation=next
	head_hash=FileAccess.get_sha256(directory+"/gen_"+str(next)+"/index.json")
	return true
static func habitat_id(chunk:String,row:Array)->String:
	return "habitat.%s.%s.%d.%d"%[chunk,row[0],int(row[1])+10000,int(row[2])+10000]

func valid_events(value:Variant,visited:Dictionary,until:float)->bool:
	if not value is Array:return false
	var allowed:Dictionary={}
	var habitats:Dictionary=preload("res://data/fox_world_m5/c2/habitats.json").data
	for chunk in habitats:
		var center:Array=ATLAS.data.anchors[chunk]
		for row in habitats[chunk]:
			allowed[habitat_id(chunk,row)]=region(Vector2(center[0]+row[1],center[1]+row[2]))
	var voices:Dictionary=preload("res://data/fox_world_m5/c2/sound_sites.json").data
	for source in voices:allowed["voice."+source]=source.get_slice(".",0)
	var seen:Dictionary={}
	var last:=0.
	for event in value:
		if not event is Dictionary or not allowed.has(event.get("id")) or not visited.has(allowed[event.id]):return false
		if event.get("channel") not in ["perception","contact","witness","hearing"] or not event.get("detail") is String:return false
		if typeof(event.get("seconds")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(event.seconds) or event.seconds<last or event.seconds>until:return false
		if event.id.begins_with("voice.") and (event.channel!="hearing" or event.id!="voice."+event.detail):return false
		if event.channel=="perception" and event.detail not in ["scent","hearing"]:return false
		if event.channel=="contact" and event.detail not in ["sniff","observe"]:return false
		last=event.seconds
		var token:String=event.id+"|"+event.channel+"|"+event.detail
		if seen.has(token):return false
		seen[token]=true
	return true
