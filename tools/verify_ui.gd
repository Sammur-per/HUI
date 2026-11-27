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
	var export_config := ConfigFile.new()
	_expect(export_config.load("res://export_presets.cfg") == OK, "Android导出配置可读取")
	var selected: PackedStringArray = export_config.get_value("preset.0", "export_files")
	for filename in DirAccess.open("res://scripts/ui").get_files():
		if filename.ends_with(".gd") and filename not in ["app_shell.gd", "home_backdrop.gd", "page_transition.gd"]:
			_expect("res://scripts/ui/" + filename in selected, "Android必须包含UI脚本: " + filename)
	var world_page: Control = pages["world"]
	_expect(not world_page.catalog_open and world_page.landing.visible, "万物启动为光环首屏")
	_expect(not shell._nav.visible and not world_page.search.visible, "标题屏不显示导航或搜索")
	world_page.open_catalog()
	_expect(world_page.library.visible and not world_page.landing.visible, "探索按钮进入内置游戏")
	world_page._open_search()
	_expect(world_page.filters.visible and world_page.search.visible and not world_page.search.has_focus(), "搜索先展示分类不抢键盘焦点")
	world_page._set_category("物质篇")
	_expect(world_page.visible_world_ids == ["permanganate"], "物质分类筛选实际内置游戏")
	world_page._set_category("动物篇")
	world_page.search.text = "狐狸"
	world_page._apply_filters()
	_expect(world_page.visible_world_ids == ["fox"], "支持直观对象名称搜索")
	world_page._set_category("宇宙篇")
	_expect(world_page.visible_world_ids.is_empty(), "未提供世界的分类为空，不伪造游戏")
	_expect(router.handle_back() == "world_landing" and world_page.catalog_open and not world_page._searching, "搜索返回目录并恢复全部分类")
	_expect(router.handle_back() == "world_landing" and world_page.landing.visible, "目录返回首屏而非退出应用")
	var menu_seconds: float = profile.data.stats.total_play_seconds
	shell._process(5.1)
	_expect(profile.data.stats.total_play_seconds == menu_seconds, "菜单停留不能计入历生时长")
	_expect(profile.data.nickname == "未名", "新版品牌只为新档采用未名")
	_expect(UITheme.copy("世界") == "万物" and UITheme.copy("我的") == "归处", "品牌导航统一")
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
	await create_timer(0.25).timeout
	_expect(pages["codex"].visible and not pages["world"].visible, "交叠过渡结束后仅目标页面可见")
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
	_expect(shell._sheet.is_open() and router.overlay == "quit", "退出提示有真实确认菜单")
	router.close_overlay()
	await _frames(20)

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
	_expect(not hero.visible, "没有存档时不伪造上次玩到")
	_expect(pages["world"]._hero_button.text == (UITheme.copy("继续旅程") if saved.ok else HomeData.text().start), "推荐卡区分开启和继续，不伪造存档")

	# 知识卡片（U3）：已知卡显示正文与来源，未知卡只显示线索
	profile.merge_legacy_facts(["fox_scent"])
	router.go("codex")
	await _frames(6)
	shell._open_fact("fox_scent")
	await _frames(10)
	_expect(shell._sheet.is_open(), "知识卡片弹层打开")
	var known_text := _sheet_text(shell._sheet)
	_expect(known_text.contains("嗅觉"), "卡片标题显示")
	_expect(known_text.contains("狐狸的嗅觉非常灵敏"), "正面显示正文")
	shell._switch_card_tab(1)
	await _frames(8)
	var source_text := _sheet_text(shell._sheet)
	_expect(source_text.contains("来源"), "来源标签页显示来源")
	_expect(source_text.contains("另一种看法"), "来源标签页含另一种看法区块")
	_expect(source_text.contains("获得时间"), "来源标签页显示获得时间")
	shell._sheet.close()
	await _frames(12)
	shell._open_fact("hare_eyes")
	await _frames(10)
	var unknown_text := _sheet_text(shell._sheet)
	_expect(unknown_text.contains("线索"), "未发现的卡片显示线索")
	var hare_answer := ""
	for fact in FactsData.load_all().get("facts", []):
		if String((fact as Dictionary).get("id", "")) == "hare_eyes":
			hare_answer = String((fact as Dictionary).get("text", ""))
	_expect(not hare_answer.is_empty() and not unknown_text.contains(hare_answer.substr(0, 10)), "未发现的卡片不剧透答案")
	shell._sheet.close()
	await _frames(12)
	# 手记阅读（U4）：注入一篇手记，只读展示
	var journals_now: Array = (profile.data.get("journals", []) as Array).duplicate(true)
	journals_now.append({
		"id": "ui-fixture", "world_id": "autumn_forest", "date": "2026-11-24T01:00:00Z",
		"title": "测试手记", "body": "这一夜风很轻，我把最后一颗浆果留在了树下。",
		"closing_line": "风停了一会儿", "discovered_fact_ids": ["fox_scent"],
	})
	profile.data["journals"] = journals_now
	shell._open_journal_reader(0)
	await _frames(10)
	var reader_text := _sheet_text(shell._sheet)
	_expect(shell._sheet.is_open() and reader_text.contains("测试手记"), "手记阅读页打开并显示标题")
	_expect(reader_text.contains("最后一颗浆果"), "手记正文显示")
	_expect(reader_text.contains("风停了一会儿"), "手记结尾话语显示")
	_expect((profile.data.get("journals", []) as Array).size() == journals_now.size(), "阅读手记不写入新记录")
	shell._sheet.close()
	await _frames(12)

	# 滚动位置记忆（U4）
	router.go("codex")
	await _frames(8)
	var codex_page: Control = pages["codex"]
	# force scrollable content so the scroll memory is actually exercised
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 900)
	codex_page.content.add_child(spacer)
	await _frames(4)
	codex_page.scroll.scroll_vertical = 120
	await _frames(3)
	var remembered: int = codex_page.scroll.scroll_vertical
	router.go("world")
	await _frames(8)
	router.go("codex")
	await _frames(10)
	_expect(remembered > 20 and codex_page.scroll.scroll_vertical == remembered, "切页后滚动位置保留")
	# 世界详情抽屉（U2）
	router.go("world")
	await _frames(4)
	shell._open_world_detail("permanganate")
	await _frames(10)
	_expect(shell._sheet.is_open(), "占位世界详情抽屉可打开")
	var disabled_count := 0
	for node in shell._sheet.find_children("*", "Button", true, false):
		if node is Button and (node as Button).disabled:
			disabled_count += 1
	_expect(disabled_count >= 1, "准备中的世界按钮置灰")
	shell._sheet.close()
	await _frames(12)
	shell._open_world_detail("fox")
	await _frames(10)
	_expect(_enabled_buttons(shell._sheet) >= 1, "可体验世界提供可用操作")
	shell._sheet.close()
	await _frames(12)

	# 进入世界：封面放大 → 洄纹 → 线程加载 → 隐藏导航（U2）
	saves.clear_save()
	shell._world_id = "fox"
	shell._start_new_journey()
	var entry_started := Time.get_ticks_msec()
	while not is_instance_valid(shell.game) and Time.get_ticks_msec() - entry_started < 12000:
		await create_timer(0.05).timeout
	await _frames(6)
	_expect(is_instance_valid(shell.game), "进入世界后实例化游戏场景")
	_expect(not shell._nav.visible and not shell._page_host.visible, "进入世界后隐藏导航与页面")
	_expect(not shell._entering, "进入流程结束后防重复触发标志复位")

	# 游戏中暂停（U4）
	_expect(shell._pause_button.visible, "进入世界后显示右上角暂停键")
	var sequence: Control = shell.game.text_sequence
	var sequence_index: int = sequence.index
	sequence._elapsed = 1.0
	var menu_touch := InputEventScreenTouch.new()
	menu_touch.pressed = true
	menu_touch.position = shell._pause_button.get_global_rect().get_center()
	sequence._input(menu_touch)
	_expect(sequence.index == sequence_index, "剧情输入不拦截暂停触摸或误推进文字")
	_expect(sequence._skip.get_global_rect().end.x < shell._pause_button.position.x, "剧情跳过按钮避开暂停")
	router.handle_back()
	await _frames(12)
	_expect(shell._sheet.is_open() and String(router.overlay) == "pause", "游戏内返回键打开暂停菜单")
	_expect(shell._sheet._panel.size.y <= shell._sheet._body.get_combined_minimum_size().y + 50, "暂停面板高度紧贴实际内容，不能残留旧面板高度")
	_expect(shell._sheet.get_parent().get_parent() is CanvasLayer, "暂停层独立覆盖游戏HUD")
	router.handle_back()
	await _frames(22)
	_expect(not shell.paused and not paused, "暂停菜单再次返回可以恢复游戏")
	shell.pause_game()
	await _frames(20)
	shell._sheet.close()
	await _frames(22)
	_expect(not shell.paused and not paused, "关闭暂停菜单同步解除暂停")
	shell.pause_game()
	await _frames(20)
	shell._confirm_restart()
	await _frames(20)
	router.handle_back()
	await _frames(20)
	_expect(shell.paused and shell._sheet.route() == "pause", "取消重开返回暂停，不误恢复或重置")
	var previous_game: Node = shell.game
	DirAccess.make_dir_absolute(saves.save_path + ".tmp")
	shell._return_home()
	_expect(shell.game == previous_game and shell.paused, "保存失败保留当前世界和暂停状态")
	DirAccess.remove_absolute(saves.save_path + ".tmp")
	shell._resume()
	await _frames(22)
	_expect(not shell._sheet.is_open() and not paused, "继续关掉暂停并解除整棵树暂停")

	# Normal save/return retains progress and goes straight to the catalog.
	shell.pause_game()
	await _frames(20)
	var act_before: int = state.get_act()
	shell._return_home()
	await _frames(25)
	_expect(not is_instance_valid(shell.game) and not paused, "正常保存返回释放世界并解除暂停")
	_expect(world_page.catalog_open and shell._nav.visible, "保存返回直达目录")
	_expect(saves.peek_save().ok and int(saves.peek_save().state.act) == act_before, "保存返回保留实际幕数")
	await _frames(4)

	# 我的：昵称与头像（U4）
	router.go("profile")
	await _frames(8)
	var profile_page: Control = pages["profile"]
	profile_page._name_edit.text = "小旅人"
	profile_page._select_avatar("star")
	profile_page._save_identity()
	_expect(String(profile.data.get("nickname", "")) == "小旅人", "昵称保存生效")
	_expect(String(profile.data.get("avatar_id", "")) == "star", "头像选择保存生效")

	# 洄归仪式壳（U4）
	shell.show_return("fox")
	await _frames(10)
	_expect(shell._ritual.is_open(), "洄归仪式可打开")
	shell._ritual.dismiss()
	await _frames(8)
	_expect(not shell._ritual.is_open(), "洄归仪式可关闭")
	var before := get_node_count()
	var order := ["world", "create", "codex", "journal", "profile"]
	for index in 100:
		router.go(order[index % order.size()])
		if index % 7 == 0:
			await process_frame
	await _frames(10)
	_expect(String(router.current) == order[99 % order.size()], "连续快速切换 100 次后停在最后一次请求的页面")
	_expect(get_node_count() <= before + 8, "连续切换不泄漏节点")
	_expect((router.history as Array).size() <= 12, "路由栈长度有上限")

	_finish()

func _sheet_text(sheet: Control) -> String:
	var out := ""
	for node in sheet.find_children("*", "Label", true, false):
		if node is Label:
			out += (node as Label).text + "\n"
	return out
func _enabled_buttons(node: Node) -> int:
	var count := 0
	for child in node.find_children("*", "Button", true, false):
		if child is Button and not (child as Button).disabled:
			count += 1
	return count
func _finish() -> void:
	print("UI_TEST ", "PASS" if failures.is_empty() else "FAIL",
		" assertions=", assertions, " shell/router/back/overlay/features/rapidnav")
	quit(0 if failures.is_empty() else 1)
