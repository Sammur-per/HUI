extends SceneTree

## verify_worlds — data-driven world shelf (U2).
## Validates the committed world directories, proves that two extra fixture worlds
## appear on the shelf without touching any shared file, and that bad meta files
## are rejected.

var assertions := 0
var failures: Array[String] = []
var fixture_root := "user://world-fixture/"

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		print("WORLD_FAIL ", message)

func _write_world(root: String, dir_name: String, meta: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(root + dir_name)
	var file := FileAccess.open(root + dir_name + "/meta.json", FileAccess.WRITE)
	if file == null:
		_expect(false, "fixture writable " + dir_name)
		return
	file.store_string(JSON.stringify(meta, "  ", false, true))
	file.close()

func _run() -> void:
	await process_frame
	var worlds: Array = WorldCatalog.load_all()
	_expect(worlds.size() >= 2, "至少两个世界目录")
	_expect(WorldCatalog.validate_all(worlds), "已提交世界的 meta 全部合法")

	var fox: Dictionary = WorldCatalog.world("fox")
	_expect(not fox.is_empty(), "幼狐世界存在")
	_expect(String(fox.get("status", "")) == "playable", "幼狐状态为 playable")
	_expect(ResourceLoader.exists(String(fox.get("entry_scene", ""))), "幼狐入口场景存在")
	_expect(WorldCatalog.canonical_id("autumn_forest") == "fox", "旧 id autumn_forest 归一到 fox")

	var perm: Dictionary = WorldCatalog.world("permanganate")
	_expect(String(perm.get("status", "")) == "preparing", "高锰酸钾为 preparing 占位")
	_expect(int(perm.get("facts_total", -1)) == 0, "占位世界知识总数为 0")

	var first_playable := String((worlds[0] as Dictionary).get("status", ""))
	_expect(first_playable == "playable", "货架按 playable 优先排序")

	# Two fixture worlds, written outside data/worlds/, must appear on the shelf.
	DirAccess.make_dir_recursive_absolute(fixture_root)
	_write_world(fixture_root, "soap", {
		"id": "soap", "name": "一块肥皂", "subtitle": "越用越小，也越用越亮。",
		"tag": "物件", "cover": "", "theme": "#A99BBE", "duration_minutes": 4,
		"status": "playable", "entry_scene": "res://scenes/main.tscn",
		"facts_total": 2, "legacy_ids": [],
	})
	_write_world(fixture_root, "marker", {
		"id": "marker", "name": "马克笔", "subtitle": "还在路上。",
		"tag": "物件", "cover": "", "theme": "#D9823B", "duration_minutes": 5,
		"status": "soon", "entry_scene": "", "facts_total": 0, "legacy_ids": [],
	})
	var with_fixtures: Array = WorldCatalog.load_all(fixture_root)
	_expect(with_fixtures.size() == 2, "夹具世界被货架扫描到（新增世界不改代码）")
	_expect(String((with_fixtures[0] as Dictionary).get("id", "")) == "soap", "夹具内 playable 排在 soon 前")
	_expect(String((with_fixtures[1] as Dictionary).get("status", "")) == "soon", "soon 状态被保留")

	# Rejections
	var bad: Dictionary = fox.duplicate(true)
	bad["id"] = "fox2"
	_expect(not WorldCatalog.validate_meta(bad, "fox"), "目录名与 id 不一致被拒")
	bad = fox.duplicate(true)
	bad["status"] = "coming"
	_expect(not WorldCatalog.validate_meta(bad, "fox"), "未知状态被拒")
	bad = fox.duplicate(true)
	bad["theme"] = "green"
	_expect(not WorldCatalog.validate_meta(bad, "fox"), "非法主题色被拒")
	bad = fox.duplicate(true)
	bad["entry_scene"] = "res://scenes/does_not_exist.tscn"
	_expect(not WorldCatalog.validate_meta(bad, "fox"), "playable 指向不存在场景被拒")
	bad = perm.duplicate(true)
	bad["entry_scene"] = "res://scenes/main.tscn"
	_expect(not WorldCatalog.validate_meta(bad, "permanganate"), "非 playable 不得带入口场景")
	bad = fox.duplicate(true)
	bad["facts_total"] = -1
	_expect(not WorldCatalog.validate_meta(bad, "fox"), "负数知识总数被拒")

	var duplicated: Array = [fox, fox.duplicate(true)]
	_expect(not WorldCatalog.validate_all(duplicated), "重复 id 被拒")

	print("WORLD_TEST ", "PASS" if failures.is_empty() else "FAIL",
		" assertions=", assertions, " catalog/legacy-alias/fixtures/sorting/rejections")
	quit(0 if failures.is_empty() else 1)
