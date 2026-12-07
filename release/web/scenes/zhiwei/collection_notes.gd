extends RefCounted
const TREE=preload("res://data/zhiwei/tree_water.json")
const NOTES=preload("res://data/zhiwei/regional_notes.json")

static func describe(volumes:Array)->String:
	var by_object:Dictionary={}
	for volume:Dictionary in volumes:
		for record in volume.get("events",[]):
			if not record is Dictionary:continue
			if record.get("kind")=="observed":
				record={"channel":"witness","detail":record.get("description",""),"id":record.entity_instance_id,"seconds":record.world_seconds}
			if record.get("channel")!="witness":continue
			var key:String=record.get("detail","")
			var object_name:=""
			var fact:=""
			var source:=""
			if record.get("id")==TREE.data.entity_id and key.begins_with("tree.water_path.v1/"):
				for part:Dictionary in TREE.data.structures:
					if key.get_slice("/",1)==part.id:
						object_name=TREE.data.object_name
						fact=part.name+" · "+part.basic
						source=TREE.data.sources[part.source].name
			else:
				for topic:String in NOTES.data:
					var note:Dictionary=NOTES.data[topic]
					if note.review_status=="human_verified" and record.get("id")==note.entity_id and key==topic+".v1/detail":
						object_name=note.title
						fact=note.basic
						source=note.institution+" · "+note.source_title
			if object_name.is_empty():continue
			if not by_object.has(object_name):by_object[object_name]=PackedStringArray()
			by_object[object_name].append("%s　%s　%.1f 秒\n%s\n来源 · %s"%[volume.life,str(volume.journey).right(8),record.seconds,fact,source])
	var sections:=PackedStringArray()
	for name:String in by_object:
		sections.append(name+"\n"+"\n".join(by_object[name]))
	return "万物手札\n\n"+("\n\n".join(sections) if not sections.is_empty() else "已收藏的经历中尚无结构观察。")
