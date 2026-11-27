extends Node
signal generation_changed
var generator: HUIWorldGenerator
var latest: Dictionary = {}
var message := "输入愿望，生成一段可亲历的生命。"
var storage_dir := "user://world_engine"

func _ready() -> void:
	generator = HUIWorldGenerator.new()
	add_child(generator)
	generator.progress.connect(func(text: String) -> void: message = text; generation_changed.emit())

func generate(prompt: String) -> void:
	if generator.busy:return
	var result := await generator.generate(prompt)
	if result.ok:
		latest = result.spec
		message = "DeepSeek 生成完成 · " + ("复用已生成内容" if result.get("cached",false) else "本次实时生成")
		if keep_world(latest):message += " · 已保存到本机"
		else:message += " · 本机保存失败，请先不要关闭当前页面"
	else:
		message = "生成未完成：" + String(result.get("message",result.get("error","未知错误")))
	generation_changed.emit()

func keep_world(spec: Dictionary) -> bool:
	var checked := WorldSpec.validate(spec)
	if not checked.ok:return false
	var session := load_session(checked.spec)
	if session == null:return false
	if FileAccess.file_exists(path_for(checked.spec.id)):return true
	return save_session(session)

func example() -> void:
	if generator.busy:return
	latest = generator.offline_example().spec
	message = "离线示例 · 非实时 AI 生成"
	generation_changed.emit()

func path_for(id: String) -> String:
	return storage_dir.path_join(id.sha256_text().substr(0,24) + ".json")

func read_session(path: String) -> HUIWorldSession:
	if not FileAccess.file_exists(path):return null
	return HUIWorldSession.restore(JSON.parse_string(FileAccess.get_file_as_string(path)))

func load_session(spec: Dictionary) -> HUIWorldSession:
	if _future_family(spec.id):return null
	var path := path_for(spec.id)
	if FileAccess.file_exists(path):
		var primary := read_session(path)
		if primary != null:return primary
		# Preserve an unreadable/future primary. Never silently reset it.
		return null
	if DirAccess.dir_exists_absolute(storage_dir):
		var backups: Array[String] = []
		for file in DirAccess.get_files_at(storage_dir):
			if file.begins_with(path.get_file()+".bak."):backups.append(file)
		backups.sort()
		backups.reverse()
		for backup in backups:
			var restored := read_session(storage_dir.path_join(backup))
			if restored != null:return restored
	var result := HUIWorldSession.new()
	return result if result.configure(spec) else null

func save_session(session: HUIWorldSession) -> bool:
	if _future_family(session.spec.id):return false
	var path := path_for(session.spec.id)
	# Unreadable/future data is protected, never silently replaced.
	if FileAccess.file_exists(path) and read_session(path) == null:return false
	if DirAccess.make_dir_recursive_absolute(storage_dir) != OK:return false
	var temp := path + ".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null:return false
	file.store_string(JSON.stringify(session.snapshot(),"",true,true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or read_session(temp) == null:return false
	var backup := path + ".bak.%020d_%020d" % [Time.get_unix_time_from_system()*1000000.0,Time.get_ticks_usec()]
	var existed := FileAccess.file_exists(path)
	if existed and DirAccess.rename_absolute(path,backup) != OK:return false
	if DirAccess.rename_absolute(temp,path) != OK:
		if existed:DirAccess.rename_absolute(backup,path)
		return false
	return true

func library() -> Array:
	var worlds: Array = []
	if not DirAccess.dir_exists_absolute(storage_dir):return worlds
	for file in DirAccess.get_files_at(storage_dir):
		if not file.ends_with(".json"):continue
		var session := read_session(storage_dir.path_join(file))
		if session != null:worlds.append(session.spec)
	return worlds

func finish(session: HUIWorldSession) -> bool:
	if not session.goals_done():return false
	var lines: Array[String] = [session.spec.identity.description]
	var names := {}
	for entity in session.spec.entities:names[entity.id] = entity.name
	var labels := {"observe":"观察了", "forage":"采集了", "share":"分享了食物给", "rest":"在此休憩："}
	for action in session.actions:lines.append(labels[action.action] + names[action.target] + "。")
	var places: Array[String] = []
	for visit in session.visits:
		for region in session.spec.regions:
			if region.id == visit.region:places.append(region.name)
	if not places.is_empty():lines.append("走过：" + "、".join(places) + "。")
	for record in session.event_history:
		for choice in record.event.choices:
			if choice.id == record.choice:lines.append("在「"+record.event.title+"」的片刻，选择了「"+choice.label+"」。")
	var journal := {"id":session.session_id,"world_id":"autumn_forest","date":Time.get_datetime_string_from_system(true) + "Z","title":session.spec.name + " · 一次归来","body":"\n".join(lines),"closing_line":"万物各有其生，而归途皆为洄。","discovered_fact_ids":session.facts.duplicate()}
	if not ProfileService.record_generated_journey(journal):return false
	session.completed = true
	return save_session(session)

func _future_family(id: String) -> bool:
	if not DirAccess.dir_exists_absolute(storage_dir):return false
	var base := path_for(id).get_file()
	for file in DirAccess.get_files_at(storage_dir):
		if file != base and file != base+".tmp" and not file.begins_with(base+".bak."):continue
		var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(storage_dir.path_join(file)))
		if value is Dictionary:
			var version: Variant = value.get("version",0)
			if (version is int or version is float) and version > HUIWorldSession.VERSION:return true
			var schema: Variant = value.get("spec",{}).get("schema_version",0) if value.get("spec") is Dictionary else 0
			if (schema is int or schema is float) and schema > 1:return true
	return false
