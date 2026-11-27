extends RefCounted
class_name WorldCatalog

## Data-driven world shelf. Every world is a directory under data/worlds/<id>/
## holding a meta.json; adding a world never touches shared code or other worlds.
##
## meta.json 必填字段：
##   id (string, 必须与目录名一致)  name  subtitle  tag
##   theme (#RRGGBB)  duration_minutes (int ≥1)  status (playable|preparing|soon)
##   facts_total (int ≥0)  entry_scene (status=playable 时必填且文件存在)
## 可选：cover（封面资源路径，空字符串表示用主题色+首字占位）、legacy_ids（旧存档里用过的 id）

const ROOT := "res://data/worlds/"
const STATUSES := ["playable", "preparing", "soon"]

static func load_all(root := ROOT) -> Array:
	var out: Array = []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	for name in dir.get_directories():
		var path: String = root + name + "/meta.json"
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (parsed is Dictionary):
			push_warning("WorldCatalog: bad json " + path)
			continue
		var meta: Dictionary = parsed
		meta["_dir"] = name
		if not validate_meta(meta, name):
			push_warning("WorldCatalog: invalid meta " + path)
			continue
		out.append(meta)
	out.sort_custom(func(a, b) -> bool:
		var rank_a: int = STATUSES.find(String(a.get("status", "soon")))
		var rank_b: int = STATUSES.find(String(b.get("status", "soon")))
		if rank_a != rank_b:
			return rank_a < rank_b
		return String(a.get("name", "")) < String(b.get("name", ""))
	)
	return out

static func validate_meta(meta: Dictionary, dir_name := "") -> bool:
	var id := String(meta.get("id", ""))
	if id.is_empty():
		return false
	if not dir_name.is_empty() and id != dir_name:
		return false
	for field in ["name", "subtitle", "tag"]:
		var value: Variant = meta.get(field)
		if not (value is String) or (value as String).strip_edges().is_empty():
			return false
	var theme := String(meta.get("theme", ""))
	if not theme.begins_with("#") or theme.length() != 7:
		return false
	var status := String(meta.get("status", ""))
	if not status in STATUSES:
		return false
	var duration: Variant = meta.get("duration_minutes", 0)
	if not (duration is int or duration is float) or int(duration) < 1 or int(duration) > 240:
		return false
	var total: Variant = meta.get("facts_total", -1)
	if not (total is int or total is float) or int(total) < 0:
		return false
	if not (meta.get("cover", "") is String):
		return false
	var scene := String(meta.get("entry_scene", ""))
	if status == "playable":
		if scene.is_empty() or not scene.begins_with("res://") or not ResourceLoader.exists(scene):
			return false
	elif not scene.is_empty():
		return false
	var legacy: Variant = meta.get("legacy_ids", [])
	if not (legacy is Array):
		return false
	return true

static func validate_all(entries: Array) -> bool:
	var seen: Dictionary = {}
	for entry in entries:
		if not (entry is Dictionary):
			return false
		var meta: Dictionary = entry
		if not validate_meta(meta, String(meta.get("_dir", ""))):
			return false
		var id := String(meta.get("id", ""))
		if seen.has(id):
			return false
		seen[id] = true
	return not entries.is_empty()

## Resolve any historical id (e.g. the old "autumn_forest") to a canonical one.
static func canonical_id(world_id: String, root := ROOT) -> String:
	for entry in load_all(root):
		if String(entry.get("id", "")) == world_id:
			return world_id
		for legacy in (entry.get("legacy_ids", []) as Array):
			if String(legacy) == world_id:
				return String(entry.get("id", ""))
	return world_id

static func world(world_id: String, root := ROOT) -> Dictionary:
	var canonical := canonical_id(world_id, root)
	for entry in load_all(root):
		if String(entry.get("id", "")) == canonical:
			return entry
	return {}

static func playable(root := ROOT) -> Array:
	var out: Array = []
	for entry in load_all(root):
		if String(entry.get("status", "")) == "playable":
			out.append(entry)
	return out

static func theme_of(meta: Dictionary) -> Color:
	var value := String(meta.get("theme", ""))
	if value.begins_with("#") and value.length() == 7:
		return Color(value)
	return UITheme.color("moss")

static func status_text(status: String) -> String:
	match status:
		"playable":
			return "可体验"
		"preparing":
			return "准备中"
		_:
			return "敬请期待"
