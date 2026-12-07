extends RefCounted
const ROOT="user://life_volumes"
static func publish(life:String,world:String,points:Array,events:Array,visits:Array,frame:Image,journey_id:String)->String:
	if journey_id.is_empty() or frame==null:return ""
	var key:=journey_id.sha256_text()
	var folder:=ROOT+"/"+key
	if FileAccess.file_exists(folder+"/volume.bin"):return key if not read_volume(key).is_empty() else ""
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return ""
	if frame.save_png(folder+"/view.png")!=OK:return ""
	var row:={"life":life,"world":world,"visits":visits.duplicate(),"points":points.duplicate(),"events":events.duplicate(true),"journey":journey_id}
	var f:=FileAccess.open(folder+"/pending",FileAccess.WRITE)
	if not f:return ""
	f.store_var(row)
	f.close()
	f=FileAccess.open(folder+"/pending",FileAccess.READ)
	if not f or f.get_var()!=row:return ""
	f.close()
	return key if DirAccess.rename_absolute(folder+"/pending",folder+"/volume.bin")==OK else ""

static func current_slot()->String:
	var slot:=selected_journey()
	if slot.is_empty():return ""
	var seen:Dictionary={}
	for depth in 4097:
		var path:=slot+"/returned"
		if DirAccess.dir_exists_absolute(path):return ""
		if not FileAccess.file_exists(path):return slot
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()!=64:return ""
		var key:=f.get_as_text()
		if seen.has(key) or read_volume(key).is_empty():return ""
		seen[key]=true
		slot="user://fox_world_after/"+key
	return ""

static func read_volume(id:String)->Dictionary:
	if id.length()!=64 or not id.is_valid_hex_number(false):return {}
	var path:=ROOT+"/"+id+"/volume.bin"
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<8:return {}
	var value=f.get_var(false)
	if not value is Dictionary:return {}
	for key:String in ["life","world","journey"]:
		if not value.get(key) is String:return {}
	for key:String in ["events","visits","points"]:
		if not value.get(key) is Array:return {}
	for p in value.points:
		if not p is Vector2 or not p.is_finite():return {}
	if value.journey.sha256_text()!=id:return {}
	if not FileAccess.file_exists(ROOT+"/"+id+"/view.png"):return {}
	return value

# Journey selection is separate from immutable v4 world snapshots and sealed volumes.
const SELECTION = "user://fox_world_journey_selection.json"
static func valid_journey(slot:String)->bool:
	if slot == "user://fox_world_seven":return true
	var prefix := "user://fox_world_journeys/"
	if not slot.begins_with(prefix):return false
	var id := slot.substr(prefix.length())
	return id.length()==32 and id.is_valid_hex_number(false)

static func journey_index()->Dictionary:
	if not FileAccess.file_exists(SELECTION):return {"version":1,"active":"user://fox_world_seven","journeys":["user://fox_world_seven"]}
	var decoder:=JSON.new()
	if decoder.parse(FileAccess.get_file_as_string(SELECTION))!=OK:return {}
	var value=decoder.data
	if not value is Dictionary or value.size()!=3 or not value.get("journeys") is Array:return {}
	if typeof(value.get("version")) not in [TYPE_INT,TYPE_FLOAT] or value.version!=1:return {}
	if not value.get("active") is String or not valid_journey(value.active):return {}
	if value.active not in value.journeys:return {}
	var seen:={}
	for slot in value.journeys:
		if not slot is String or not valid_journey(slot) or seen.has(slot):return {}
		if slot!="user://fox_world_seven" and not DirAccess.dir_exists_absolute(slot):return {}
		seen[slot]=true
	return value

static func selected_journey()->String:
	return str(journey_index().get("active",""))

static func list_journeys()->Array:
	return journey_index().get("journeys",[]).duplicate()

static func write_selection(value:Dictionary)->bool:
	var file:=FileAccess.open(SELECTION+".tmp",FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(value));file.close()
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(SELECTION+".tmp"))
	if not parsed is Dictionary or parsed.get("active")!=value.active or parsed.get("journeys")!=value.journeys:return false
	return DirAccess.rename_absolute(SELECTION+".tmp",SELECTION)==OK

static func select_journey(slot:String)->bool:
	var value:=journey_index()
	if value.is_empty() or slot not in value.journeys:return false
	value.active=slot
	return write_selection(value)

static func start_new_journey()->bool:
	var value:=journey_index()
	if value.is_empty():return false
	var id:=Crypto.new().generate_random_bytes(16).hex_encode()
	var slot:="user://fox_world_journeys/"+id
	if DirAccess.dir_exists_absolute(slot):return false
	if DirAccess.make_dir_recursive_absolute(slot)!=OK:return false
	value.journeys.append(slot);value.active=slot
	return write_selection(value)

static func frozen_hash(data:PackedByteArray)->String:
	var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(data)
	return hash.finish().hex_encode()

static func valid_frozen_parts(parts:Variant)->bool:
	if not parts is Dictionary or not parts.get("world") is Dictionary or not parts.get("creek_v3") is Dictionary:return false
	var world:Dictionary=parts.world
	if not world.get("position") is Vector2 or not world.position.is_finite():return false
	if not world.get("visits") is Array or not world.get("region_events") is Array:return false
	var anchors:Dictionary=preload("res://data/fox_world_m5/c1/routes.json").data.anchors
	if parts.size()!=anchors.size()+2:return false
	for key in anchors:
		if not parts.get(key) is Array:return false
	return true

static func read_frozen_world(key:String)->Dictionary:
	var volume:=read_volume(key)
	if volume.is_empty():return {}
	var path:=ROOT+"/"+key+"/frozen_world.bin"
	if not FileAccess.file_exists(path):return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<8 or file.get_length()>67108864:return {}
	var envelope=file.get_var(false)
	if not envelope is Dictionary:return {}
	if typeof(envelope.get("version")) not in [TYPE_INT,TYPE_FLOAT] or envelope.version!=1 or envelope.get("journey")!=volume.journey:return {}
	if not envelope.get("data") is PackedByteArray or not envelope.get("sha256") is String:return {}
	if frozen_hash(envelope.data)!=envelope.sha256:return {}
	var parts=bytes_to_var(envelope.data)
	return parts if valid_frozen_parts(parts) else {}

static func write_frozen_world(key:String,parts:Dictionary)->bool:
	var volume:=read_volume(key)
	if volume.is_empty() or not valid_frozen_parts(parts):return false
	var path:=ROOT+"/"+key+"/frozen_world.bin"
	if FileAccess.file_exists(path):return read_frozen_world(key)==parts
	var data:=var_to_bytes(parts)
	if data.size()>66000000:return false
	var file:=FileAccess.open(path+".pending",FileAccess.WRITE)
	if not file:return false
	file.store_var({"version":1,"journey":volume.journey,"data":data,"sha256":frozen_hash(data)});file.close()
	if DirAccess.rename_absolute(path+".pending",path)!=OK:return false
	return read_frozen_world(key)==parts

# Optional camera geometry keeps old volume.bin and v4 snapshots unchanged.
static func valid_view_geometry(key:String,value:Variant)->bool:
	var volume:=read_volume(key)
	if volume.is_empty() or not value is Dictionary or value.size()!=3:return false
	if typeof(value.get("version")) not in [TYPE_INT,TYPE_FLOAT] or value.version!=1 or value.get("journey")!=volume.journey:return false
	if not value.get("frames") is Array or value.frames.is_empty() or value.frames.size()>64:return false
	var seen:={}
	for frame in value.frames:
		if not frame is Dictionary or frame.size()!=3:return false
		var name=frame.get("file")
		if not name is String or name in seen:return false
		if name!="view.png" and (not name.ends_with(".jpg") or name.trim_suffix(".jpg") not in volume.visits):return false
		if name.contains("/") or name.contains("\\") or name.contains(".."):return false
		var rect=frame.get("world_rect")
		if not rect is Rect2 or not rect.position.is_finite() or not rect.size.is_finite() or rect.size.x<=0 or rect.size.y<=0:return false
		if rect.size.x>100000 or rect.size.y>100000 or rect.position.abs().x>1000000 or rect.position.abs().y>1000000:return false
		if not frame.get("image_sha256") is String or frame.image_sha256.length()!=64:return false
		var path:String=ROOT+"/"+key+"/"+name
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=frame.image_sha256:return false
		seen[name]=true
	return true

static func read_view_geometry(key:String)->Dictionary:
	var path:=ROOT+"/"+key+"/view_geometry.bin"
	if not FileAccess.file_exists(path):return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<8 or file.get_length()>65536:return {}
	var value=file.get_var(false)
	return value if valid_view_geometry(key,value) else {}

static func write_view_geometry(key:String,data:Dictionary)->bool:
	if not valid_view_geometry(key,data):return false
	var path:=ROOT+"/"+key+"/view_geometry.bin"
	if FileAccess.file_exists(path):return read_view_geometry(key)==data
	var file:=FileAccess.open(path+".pending",FileAccess.WRITE)
	if not file:return false
	file.store_var(data);file.close()
	if DirAccess.rename_absolute(path+".pending",path)!=OK:return false
	return read_view_geometry(key)==data
