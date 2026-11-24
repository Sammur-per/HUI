extends SceneTree

## verify_ui — headless regression for the new AppShell (U1 architecture).
## Covers: five preloaded pages, single-visible invariant, router stack, Android
## back order, overlay close, feature gating (soon → ComingSoon), conditional
## continue card, rapid-nav stability and node-leak.

const ProfileScript = preload("res://scripts/core/profile_service.gd")

var state: Node
var saves: Node
var profile: Node
var router: Node
var shell: Control
var assertions := 0
var failures: Array[String] = []
var folder := "user://ui-verification/"

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		print("UI_FAIL ", message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	profile = root.get_node("ProfileService")
	router = root.get_node("UIRouter")
	profile.configure(state, folder + "profile.json")
	saves.configure(state, folder + "save.json")
	ProfileScript.erase_family(profile.profile_path)
	ProfileScript.erase_family(saves.save_path)
	profile.load_profile()
	saves.clear_save()

	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	await _frames(6)
	shell = current_scene
	_expect(shell != null, "app.tscn 载入新外壳")
	if shell == null:
		_finish()
		return
	shell._transition.set("visible", false)

	var pages: Dictionary = shell.pages
	_expect(pages.size() == 5, "五个导航页已预实例化")
	for key in ["world", "create", "codex", "journal", "profile"]:
		_expect(pages.has(key), "页面存在: " + key)

	var visible_count := 0
	for key in pages:
		var page: Control = pages[key]
		if page.visible:
			visible_count += 1
	_expect(visible_count == 1, "同一时刻只有一个页面可见")
	_expect(String(router.current) == "world", "启动落在世界页")
	_expect(pages["world"].process_mode == Node.PROCESS_MODE_INHERIT, "当前页 process 开启")

	router.go("codex")
	await _frames(8)
	_expect(String(router.current) == "codex", "导航切换到图鉴")
	_expect(pages["codex"].visible and not pages["world"].visible, "页面可见性随导航更新")
	_expect(pages["world"].process_mode == Node.PROCESS_MODE_DISABLED, "隐藏页停止 process")

	router.handle_back()
	await _frames(8)
	_expect(String(router.current) == "world", "返回键弹回上一页")

	var quit_hit := [false]
	var on_quit := func() -> void: quit_hit[0] = true
	router.quit_requested.connect(on_quit)
	router.handle_back()
	await _frames(3)
	_expect(quit_hit[0], "世界页返回触发退出确认")
	router.quit_requested.disconnect(on_quit)

	router.go("profile")
	await _frames(6)
	router.open_overlay("settings")
	await _frames(10)
	_expect(shell._sheet.is_open(), "设置弹层打开")
	router.handle_back()
	await _frames(12)
	_expect(not shell._sheet.is_open() and String(router.overlay).is_empty(), "返回键先关弹层再退页")

	router.go("create")
	await _frames(6)
	pages["create"].soon_requested.emit()
	await _frames(10)
	_expect(shell._sheet.is_open(), "soon 入口进入 ComingSoon 而不是空白页")
	var labels := 0
	for node in shell._sheet.find_children("*", "Label", true, false):
		if node is Label and not (node as Label).text.is_empty():
			labels += 1
	_expect(labels >= 2, "ComingSoon 含说明文字")
	router.close_overlay()
	await _frames(12)

	var saved: Dictionary = saves.peek_save()
	var hero: Control = pages["world"].hero
	_expect(hero.visible == bool(saved.get("ok", false)), "继续卡仅在有效存档时显示")

	var before := get_node_count()
	var order := ["world", "create", "codex", "journal", "profile"]
	for index in 60:
		router.go(order[index % order.size()])
		if index % 7 == 0:
			await process_frame
	await _frames(10)
	_expect(String(router.current) == order[59 % order.size()], "连续快速切换后停在最后一次请求的页面")
	_expect(get_node_count() <= before + 8, "连续切换不泄漏节点")
	_expect((router.history as Array).size() <= 12, "路由栈长度有上限")

	_finish()

func _finish() -> void:
	print("UI_TEST ", "PASS" if failures.is_empty() else "FAIL",
		" assertions=", assertions, " shell/router/back/overlay/features/rapidnav")
	quit(0 if failures.is_empty() else 1)
