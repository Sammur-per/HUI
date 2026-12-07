class_name HuiAssetPack
extends RefCounted
## Optional pack API; never installed as autoload, never used by the AI allowlist.
var records: Dictionary = {}
var _resource_cache: Dictionary = {}
var _physical_loads := 0
var aliases := {
 "hui.fox.idle.v1":"hui.m4b.x01.fox_pose_0.v1",
 "hui.flower.white.v1":"hui.m4b.x01.white_flowers.v1",
 "hui.rock.large.v1":"hui.m4b.x01.large_rock.v1",
 "hui.tree.ancient.a.v1":"hui.m4b.tree.ancient.a.v1",
 "hui.tree.ancient.b.v1":"hui.m4b.tree.ancient.b.v1",
 "hui.tree.ancient.c.v1":"hui.m4b.tree.ancient.c.v1",
 "hui.stream":"hui.m4b.stream.r3.v1"}
func _init() -> void:
 var rows: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/runtime/m4b/catalog.json"))
 if rows is Array:
  for row in rows:
   if row is Dictionary and row.get("quality_status")=="runtime_ready" and row.get("ai_callable",true)==false:
    records[row.asset_id]=row
func metadata(asset_id: String) -> Dictionary:
 return records.get(aliases.get(asset_id,asset_id),{}).duplicate(true)
func find(tags: Array[String]) -> Array[Dictionary]:
 var results: Array[Dictionary]=[]
 for row: Dictionary in records.values():
  var matches:=true
  for tag in tags:
   if not tag in row.semantic_tags:matches=false
  if matches:results.append(row.duplicate(true))
 return results
func get_resource(asset_id: String) -> Resource:
 var row:=metadata(asset_id)
 if row.is_empty():return null
 var path: String=row.get("runtime_path","")
 if not path.begins_with("res://assets/runtime/m4b/") or ".." in path:return null
 return _cached_load(path)
func _cached_load(path: String) -> Resource:
 if not path.begins_with("res://assets/runtime/m4b/") or ".." in path or not ResourceLoader.exists(path):return null
 if _resource_cache.has(path):return _resource_cache[path]
 var resource: Resource=load(path)
 if resource!=null:
  _resource_cache[path]=resource
  _physical_loads+=1
 return resource
func cache_stats() -> Dictionary:
 return {"resources":_resource_cache.size(),"physical_loads":_physical_loads}
func animation_frame_layers(asset_id: String,state: String,index: int) -> Dictionary:
 var row:=metadata(asset_id)
 if row.get("kind")!="animation" or index<0:return {}
 var frames: Array=row.technical.get("frame_color_layers",{}).get(state,[])
 if index>=frames.size():return {}
 var result: Dictionary={}
 for key: String in ["color","line","mask"]:
  var resource:=_cached_load(frames[index].get(key,""))
  if not resource is Texture2D:return {}
  result[key]=resource
 return result
func instantiate(asset_id: String) -> Node:
 var resource:=get_resource(asset_id)
 if resource is PackedScene:return resource.instantiate()
 return null
func resolve_for_ai(_asset_id: String) -> Resource:
 return null # User explicitly paused AI engine and withheld calling permission.
func get_audio(asset_id: String,loop: bool=false) -> AudioStream:
 var resource:=get_resource(asset_id)
 if not resource is AudioStream:return null
 var stream: AudioStream=resource.duplicate()
 if stream is AudioStreamWAV:
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
  stream.loop_begin=0
  stream.loop_end=int(round(stream.get_length()*stream.mix_rate))
 elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:stream.loop=loop
 return stream
