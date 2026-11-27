extends Control

## AppShell — the single persistent shell. NavRail + PageHost + SheetHost + Toast
## + HuiTransition + perf overlay. Pages are instantiated once and only toggled;
## navigation never calls change_scene.

const Pages := preload("res://scripts/ui/ui_pages.gd")
const UI_SHEET := preload("res://scripts/ui/ui_sheet.gd")
const UI_NAV := preload("res://scripts/ui/ui_nav_rail.gd")
const HUI_TRANSITION := preload("res://scripts/ui/hui_transition.gd")
const PERF_OVERLAY := preload("res://scripts/ui/ui_perf_overlay.gd")
const HUI_RETURN := preload("res://scripts/ui/hui_return.gd")

var words: Dictionary = {}
var pages: Dictionary = {}
var current := "world"

var _chrome: Control
var _nav: Control
var _page_host: Control
var _game_host: Node
var _sheet: Control
var _toast: Label
var _transition: Control
var _perf: Control
var _pause_button: Button
var _pause_status: Label
var _ritual: Control
var _nav_tween: Tween

var game: Node = null
var paused := false
var _world_id := "fox"
var _toast_tween: Tween
var _play_seconds := 0.0
var _focused := true
var _entering := false
var _last_instantiate_ms := 0.0
var _page_snapshots: Dictionary = {}

func _ready() -> void:
	MusicService.play_theme("navigation")
	process_mode = Node.PROCESS_MODE_ALWAYS
	words = HomeData.text()
	theme = UITheme.theme()
	# 宽屏（20:9 手机）按视口宽度放大界面层，避免文字过小；1280 宽以下保持 1.0
	UITheme.set_scale(get_viewport_rect().size.x / 1280.0)
	UIRouter.attach()
	_build_chrome()
	_build_pages()
	UIRouter.nav_changed.connect(_on_nav_changed)
	UIRouter.overlay_changed.connect(_on_overlay_changed)
	UIRouter.quit_requested.connect(_on_quit_requested)
	UIRouter.game_back.connect(_handle_game_back)
	_show_page("world", "")
	if get_tree().root.has_meta("hui_from_entrance"):
		get_tree().root.remove_meta("hui_from_entrance")
		pages["world"].open_catalog()
	else:
		pages["world"]._reveal(pages["world"].landing)
	print("HUI_UI_BOOT viewport=", get_viewport_rect().size, " screen=", DisplayServer.screen_get_size(), " renderer=", RenderingServer.get_video_adapter_name(), " debug=", OS.is_debug_build())

# ---------------------------------------------------------------- chrome

func _build_chrome() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = UITheme.color("paper")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_page_host = Control.new()
	_page_host.name = "PageHost"
	_page_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page_host.offset_left = UITheme.space("rail", 96)
	_page_host.offset_right = -UITheme.space("page", 28)
	add_child(_page_host)

	_game_host = Node.new()
	_game_host.name = "GameHost"
	_game_host.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_game_host)

	_nav = UI_NAV.new()
	_nav.name = "NavRail"
	_nav.position = Vector2.ZERO
	_nav.size = Vector2(UITheme.space("rail", 96), get_viewport_rect().size.y)
	add_child(_nav)
	_nav.navigate.connect(_on_nav_tapped)
	_nav.setup([
		{"page": "world", "title": UITheme.copy("世界"), "icon": "world"},
		{"page": "create", "title": UITheme.copy("创作"), "icon": "create"},
		{"page": "codex", "title": "图鉴", "icon": "codex"},
		{"page": "journal", "title": "手记", "icon": "journal"},
		{"page": "profile", "title": UITheme.copy("我的"), "icon": "me"},
	])

	var overlay_layer := CanvasLayer.new()
	overlay_layer.name = "AppOverlay"
	overlay_layer.layer = 30
	add_child(overlay_layer)
	_chrome = Control.new()
	_chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome.theme = theme
	overlay_layer.add_child(_chrome)

	_sheet = UI_SHEET.new()
	_sheet.name = "SheetHost"
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chrome.add_child(_sheet)
	_sheet.closed.connect(_on_sheet_closed)

	_transition = HUI_TRANSITION.new()
	_transition.name = "HuiTransition"
	_chrome.add_child(_transition)

	_toast = UIKit.label("", UITheme.size("body", 16), true)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -118
	_toast.offset_bottom = -74
	_toast.modulate = Color(1, 1, 1, 0.0)
	_chrome.add_child(_toast)

	_perf = PERF_OVERLAY.new()
	_perf.name = "PerfOverlay"
	_chrome.add_child(_perf)

	# 游戏中右上角暂停键；进入世界才显示（进入/退出由 _enter_world / _exit_world 控制）
	_pause_button = UIKit.button("Ⅱ", UIKit.Variant.SECONDARY, pause_game)
	_pause_button.tooltip_text = "暂停"
	_pause_button.position = Vector2(get_viewport_rect().size.x - 88, 20)
	_pause_button.size = Vector2(56, UITheme.space("touch", 48))
	_pause_button.visible = false
	_chrome.add_child(_pause_button)
	_chrome.move_child(_pause_button, 0)

	_ritual = HUI_RETURN.new()
	_ritual.name = "ReturnRitual"
	_chrome.add_child(_ritual)
	_ritual.journal_requested.connect(func() -> void: UIRouter.go("journal"))

	get_viewport().size_changed.connect(_on_resize)

func _build_pages() -> void:
	var specs := [
		["world", Pages.WorldPage.new()],
		["create", Pages.CreatePage.new()],
		["codex", Pages.CodexPage.new()],
		["journal", Pages.JournalPage.new()],
		["profile", Pages.ProfilePage.new()],
	]
	for spec in specs:
		var page: Control = spec[1]
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		page.process_mode = Node.PROCESS_MODE_DISABLED
		_page_host.add_child(page)
		pages[String(spec[0])] = page
	_wire_page_signals()

func _wire_page_signals() -> void:
	var world: Control = pages.get("world")
	if world != null:
		UIRouter.world_back = world.back_to_landing
		world.title_mode_changed.connect(_sync_title_layout)
		world.settings_requested.connect(func() -> void: UIRouter.open_overlay("settings"))
		world.entrance_requested.connect(func() -> void:
			UIRouter.reset_to_world()
			UIRouter.attached = false
			get_tree().change_scene_to_file("res://scenes/world_entrance.tscn"))
		world.open_world.connect(_open_world_detail)
		world.continue_journey.connect(_continue_journey)
	var create: Control = pages.get("create")
	if create != null:
		create.soon_requested.connect(func() -> void: _open_coming_soon("ai_create"))
		create.ask_hui_requested.connect(_open_ask_hui)
		create.menu_requested.connect(_open_creation_menu)
		create.enter_generated.connect(_enter_generated)
		create.replay_generated.connect(func(spec: Dictionary) -> void:_enter_generated(spec,true))
	var journal: Control = pages.get("journal")
	if journal != null:
		journal.open_journal.connect(_open_journal_reader)
	var codex: Control = pages.get("codex")
	if codex != null:
		codex.open_fact.connect(_open_fact)
	var profile: Control = pages.get("profile")
	if profile != null:
		profile.open_settings.connect(func() -> void: UIRouter.open_overlay("settings"))
		profile.open_about.connect(func() -> void: UIRouter.open_overlay("about"))

# ---------------------------------------------------------------- navigation

func _on_nav_tapped(page: String) -> void:
	UIRouter.go(page)

func _on_nav_changed(page: String, previous: String) -> void:
	_show_page(page, previous)

func _show_page(page: String, previous: String) -> void:
	current = page
	_sync_title_layout(page == "world" and not pages["world"].catalog_open)
	if is_instance_valid(_nav):
		_nav.select(page)
	var target: Control = pages.get(page)
	if not is_instance_valid(target):
		return
	if _nav_tween != null and _nav_tween.is_valid():
		_nav_tween.kill()
	for key in pages:
		var node: Control = pages[key]
		if not is_instance_valid(node) or node == target:
			continue
		# UIPage.activate keeps scroll memory and stops processing on hidden pages
		if node.has_method("activate"):
			node.activate(false)
			if String(key) == previous and not _reduced_motion():
				node.visible = true
				node.modulate.a = 1.0
		else:
			node.visible = false
			node.process_mode = Node.PROCESS_MODE_DISABLED
			node.set_process(false)
			node.set_process_input(false)
	var snapshot := JSON.stringify(ProfileService.data.get("collected_facts", [])) if page == "codex" else (JSON.stringify(ProfileService.data.get("journals", [])) if page == "journal" else JSON.stringify(ProfileService.data))
	if page in ["world", "codex", "profile", "journal"] and _page_snapshots.get(page, "") != snapshot:
		if page == "world":
			target.refresh()
		else:
			for child in target.content.get_children():
				target.content.remove_child(child)
				child.queue_free()
			target.build()
	_page_snapshots[page] = snapshot
	if target.has_method("activate"):
		target.activate(true)
	else:
		target.visible = true
		target.process_mode = Node.PROCESS_MODE_INHERIT
		target.set_process(true)
		target.set_process_input(true)
	if previous.is_empty() or _reduced_motion():
		target.modulate = Color(1, 1, 1, 1)
		target.position = Vector2.ZERO
		return
	target.modulate = Color(1, 1, 1, 0.0)
	target.position = Vector2(UITheme.motion("nav_shift", 12), 0)
	_nav_tween = UITheme.ease_in_out(create_tween().set_parallel(true))
	_nav_tween.tween_property(target, "modulate:a", 1.0, UITheme.seconds("nav_ms", 0.22))
	_nav_tween.tween_property(target, "position", Vector2.ZERO, UITheme.seconds("nav_ms", 0.22))
	var outgoing: Control = pages.get(previous)
	if is_instance_valid(outgoing) and outgoing != target:
		_nav_tween.tween_property(outgoing, "modulate:a", 0.0, UITheme.seconds("nav_ms", 0.22))
		_nav_tween.chain().tween_callback(func() -> void:
			outgoing.visible = false
			outgoing.modulate.a = 1.0)

func _reduced_motion() -> bool:
	return UITheme.reduced_motion() or UITheme.motion("nav_ms", 220) <= 1.0

func _sync_title_layout(active: bool) -> void:
	if not is_instance_valid(_nav):
		return
	_nav.visible = not active and not is_instance_valid(game)
	_page_host.offset_left = UITheme.space("page", 28) if active else UITheme.space("rail", 168)
	var world: Control = pages.get("world")
	if is_instance_valid(world):
		world.content.custom_minimum_size.x = minf(1180.0, get_viewport_rect().size.x - _page_host.offset_left - UITheme.space("page", 28) * 2)

func _on_resize() -> void:
	if is_instance_valid(_nav):
		_nav.size = Vector2(UITheme.space("rail", 168), get_viewport_rect().size.y)
	if is_instance_valid(_pause_button):
		# Same safe-area conversion as the gameplay touch controls.
		var safe := DisplayServer.get_display_safe_area()
		var screen_size := DisplayServer.screen_get_size()
		var right := maxf(0.0, screen_size.x - safe.end.x) if safe.size.x > 0 else 0.0
		var top := maxf(0.0, safe.position.y) if safe.size.y > 0 else 0.0
		var factor := get_viewport_rect().size.x / maxf(1.0, screen_size.x)
		_pause_button.position = Vector2(get_viewport_rect().size.x - 80 - right * factor, 20 + top * factor)
	if is_instance_valid(game) and is_instance_valid(game.text_sequence):
		game.text_sequence.set_menu_exclusion(_pause_button.get_global_rect())
	if not pages.is_empty():
		_sync_title_layout(current == "world" and not pages["world"].catalog_open)

# ---------------------------------------------------------------- overlays

func _on_overlay_changed(route: String, opened: bool) -> void:
	if not opened:
		# the router is the source of truth: a programmatic close must close the sheet
		if is_instance_valid(_sheet) and _sheet.is_open():
			_sheet.close()
		return
	if opened:
		match route:
			"settings":
				_open_settings()
			"about":
				_open_about()
			"pause":
				_open_pause()
			"world_detail":
				_open_world_detail(_world_id)
			_:
				pass

func _on_sheet_closed(route: String) -> void:
	UIRouter.overlay = ""
	UIRouter.overlay_history.clear()
	if is_instance_valid(game) and paused:
		if route == "pause":
			paused = false
			get_tree().paused = false
		else:
			UIRouter.open_overlay("pause")

func _handle_game_back() -> void:
	if _entering:
		return
	if not paused:
		pause_game()
	elif _sheet.route() == "pause":
		_resume()
	elif _sheet.is_open():
		UIRouter.overlay = "pause"
		_open_pause()
	else:
		_resume()

func toast(message: String) -> void:
	if not is_instance_valid(_toast):
		return
	_toast.text = message
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.modulate = Color(1, 1, 1, 1.0)
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.35)

var _card_fact: Dictionary = {}
var _card_tab := 0
var _card_body_ref: VBoxContainer

func _open_fact(fact_id: String) -> void:
	var facts: Array = FactsData.load_all().get("facts", [])
	for fact in facts:
		if String((fact as Dictionary).get("id", "")) == fact_id:
			_card_fact = fact
			_card_tab = 0
			_sheet.open("knowledge_card", _card_body)
			return
	toast("还没有这张卡片")

## 知识卡片详情：两个标签页（正面 / 来源与另一种看法），不做翻转动画。
func _card_body() -> Control:
	var known: bool = ProfileService.collected(String(_card_fact.get("id", "")))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title := UIKit.label(String(_card_fact.get("title", "")), UITheme.size("world_title", 28), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var world_id := String(_card_fact.get("world_id", ""))
	var meta: Dictionary = WorldCatalog.world(world_id)
	if not meta.is_empty():
		head.add_child(UIKit.chip(String(meta.get("name", "")), Color(WorldCatalog.theme_of(meta), 0.22)))
	body.add_child(head)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	var front := UIKit.button("正面", UIKit.Variant.TEXT, func() -> void: _switch_card_tab(0))
	var source := UIKit.button("来源与另一种看法", UIKit.Variant.TEXT, func() -> void: _switch_card_tab(1))
	for index in 2:
		var tab: Button = [front, source][index]
		tab.add_theme_color_override("font_color", UITheme.color("ink") if index == _card_tab else Color(UITheme.color("ink_soft"), 0.75))
		tabs.add_child(tab)
	body.add_child(tabs)
	body.add_child(UIKit.rule())

	var holder := VBoxContainer.new()
	holder.name = "CardTabBody"
	holder.add_theme_constant_override("separation", 10)
	body.add_child(holder)
	_card_body_ref = body
	_fill_card_tab(holder, known)
	return body

func _switch_card_tab(index: int) -> void:
	_card_tab = index
	var body: VBoxContainer = _card_body_ref
	if not is_instance_valid(body):
		return
	for child in body.get_children():
		if child is Button and String((child as Button).text) in ["正面", "来源与另一种看法"]:
			var is_current: bool = ((child as Button).text == "正面" and index == 0) or ((child as Button).text != "正面" and index == 1)
			(child as Button).add_theme_color_override("font_color",
				UITheme.color("ink") if is_current else Color(UITheme.color("ink_soft"), 0.75))
	var holder := body.get_node_or_null("CardTabBody")
	if holder != null:
		for child in holder.get_children():
			child.queue_free()
		_fill_card_tab(holder, ProfileService.collected(String(_card_fact.get("id", ""))))

func _fill_card_tab(holder: Node, known: bool) -> void:
	if _card_tab == 0:
		var art := Panel.new()
		art.custom_minimum_size = Vector2(0, 132)
		art.add_theme_stylebox_override("panel", UITheme.flat_box(
			UITheme.color("selected") if known else Color(UITheme.color("ink"), 0.10), "md"))
		var glyph := UIKit.label(String(_card_fact.get("title", "?")).substr(0, 1) if known else "？", 44, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.add_theme_color_override("font_color", Color(UITheme.color("ink"), 0.85 if known else 0.35))
		art.add_child(glyph)
		holder.add_child(art)
		if known:
			holder.add_child(UIKit.wrap_label(String(_card_fact.get("text", "")), UITheme.size("body", 16)))
			holder.add_child(UIKit.label("第 %d 幕 · %s" % [int(_card_fact.get("act", 1)), String(_card_fact.get("title", ""))],
				UITheme.size("caption", 13), false, true))
		else:
			holder.add_child(UIKit.wrap_label("线索：" + String(_card_fact.get("hint", "")), UITheme.size("body", 16)))
			if OS.is_debug_build():
				holder.add_child(UIKit.label("还没有遇见 · 调试包可见线索", UITheme.size("caption", 13), false, true))
	else:
		var source_title := String(_card_fact.get("source_title", "待核对"))
		holder.add_child(UIKit.label("来源", UITheme.size("section", 20), true))
		holder.add_child(UIKit.wrap_label(source_title, UITheme.size("body", 16)))
		var url := String(_card_fact.get("source_url", ""))
		if not url.is_empty():
			holder.add_child(UIKit.wrap_label(url, UITheme.size("caption", 13), Color(UITheme.color("water"), 0.95)))
		var verified: bool = bool(_card_fact.get("verified", false))
		if OS.is_debug_build() and not verified:
			holder.add_child(UIKit.chip("待核对", Color(UITheme.color("vermilion"), 0.18)))
		holder.add_child(UIKit.label("另一种看法", UITheme.size("section", 20), true))
		holder.add_child(UIKit.wrap_label("这一条还没有写下另一种看法。它会被留给更懂的人。", UITheme.size("body", 16),
			Color(UITheme.color("ink_soft"), 0.95)))
		var stamp: Variant = ProfileService.first_discovered_at(String(_card_fact.get("id", "")))
		var when := "旧旅程导入，时间未知" if (stamp == null and known) else String(stamp) if stamp != null else "尚未收集"
		holder.add_child(UIKit.label("获得时间：" + when, UITheme.size("caption", 13), false, true))
## 手记阅读：杂志式排版（日期 / 世界 / 标题 / 正文 / 结尾话语），只读不写。
func _open_journal_reader(index: int) -> void:
	var journals: Array = ProfileService.data.get("journals", [])
	if index < 0 or index >= journals.size():
		toast("还没有这篇手记")
		return
	var entry: Dictionary = journals[index]
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	var meta: Dictionary = WorldCatalog.world(String(entry.get("world_id", "")))
	var kicker := "%s · %s" % [String(entry.get("date", "")), String(meta.get("name", entry.get("world_id", "")))]
	body.add_child(UIKit.label(kicker, UITheme.size("caption", 13), false, true))
	body.add_child(UIKit.label(String(entry.get("title", "未命名")), UITheme.size("world_title", 28) + 4, true))
	body.add_child(UIKit.rule())
	body.add_child(UIKit.wrap_label(String(entry.get("body", "")), UITheme.size("body", 16) + 1))
	var closing := String(entry.get("closing_line", ""))
	if not closing.is_empty():
		body.add_child(UIKit.rule())
		var closing_label := UIKit.wrap_label(closing, UITheme.size("body", 16), Color(UITheme.color("ink_soft"), 0.95))
		closing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		body.add_child(closing_label)
	_sheet.open("journal_reader", func() -> Control: return body, UI_SHEET.Kind.DRAWER)

func _open_coming_soon(feature_id: String) -> void:
	var note := UIRouter.feature_note(feature_id)
	var title := String(UIRouter.feature(feature_id).get("title", "敬请期待"))
	_sheet.open("soon:" + feature_id, func() -> Control: return UIKit.coming_soon(title, note))

func _open_world_detail(world_id: String) -> void:
	_world_id = world_id
	var entry := _world_entry(world_id)
	if entry.is_empty():
		return
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)

	var cover := Panel.new()
	cover.custom_minimum_size = Vector2(0, 168)
	cover.add_theme_stylebox_override("panel", UITheme.flat_box(WorldCatalog.theme_of(entry), "md"))
	var cover_path := String(entry.get("cover", ""))
	if not cover_path.is_empty() and ResourceLoader.exists(cover_path):
		var tex := TextureRect.new()
		tex.texture = load(cover_path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		cover.add_child(tex)
	else:
		var glyph := UIKit.label(String(entry.get("name", "?")).substr(0, 1), 56, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
		cover.add_child(glyph)
	body.add_child(cover)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	var title := UIKit.label(String(entry.get("name", UITheme.copy("世界"))), UITheme.size("world_title", 28), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(UIKit.chip(String(entry.get("tag", "动物")), Color(WorldCatalog.theme_of(entry), 0.22)))
	body.add_child(title_row)
	body.add_child(UIKit.label(String(entry.get("subtitle", "")), UITheme.size("body", 16), false, true))

	var status := String(entry.get("status", "soon"))
	var facts: Array = FactsData.load_all().get("facts", [])
	var found := 0
	for fact in facts:
		if ProfileService.collected(String((fact as Dictionary).get("id", ""))):
			found += 1
	var total: int = int(entry.get("facts_total", facts.size()))
	body.add_child(UIKit.rule())
	body.add_child(UIKit.label("知识 %d / %d · 预计 %d 分钟" % [found, total, int(entry.get("duration_minutes", 10))],
		UITheme.size("caption", 13), false, true))

	var peek: Dictionary = SaveService.peek_save()
	var live: bool = bool(peek.get("ok", false))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	if status == "playable" and peek.get("status") == "future":
		body.add_child(UIKit.wrap_label(words.save_future, UITheme.size("body", 16)))
		var protected := UIKit.button(words.save_future_title, UIKit.Variant.SECONDARY)
		protected.disabled = true
		actions.add_child(protected)
	elif status == "playable" and peek.get("status") == "corrupt":
		body.add_child(UIKit.wrap_label(words.save_corrupt, UITheme.size("body", 16)))
		actions.add_child(UIKit.button(UITheme.copy("重新开始"), UIKit.Variant.PRIMARY, _confirm_restart))
	elif status == "playable":
		if live:
			actions.add_child(UIKit.button("继续此生", UIKit.Variant.PRIMARY, _continue_journey))
			actions.add_child(UIKit.button(UITheme.copy("重新开始"), UIKit.Variant.SECONDARY, _confirm_restart))
		else:
			actions.add_child(UIKit.button("开启此生", UIKit.Variant.PRIMARY, _start_new_journey))
	else:
		var disabled := UIKit.button(WorldCatalog.status_text(status), UIKit.Variant.SECONDARY)
		disabled.disabled = true
		actions.add_child(disabled)
	body.add_child(actions)
	if status != "playable":
		var note := "这个世界还在搭建中，货架会随它上线自动变成可体验。"
		if status == "soon":
			note = "这个世界只是许了一个愿，还没有开始生长。"
		body.add_child(UIKit.wrap_label(note, UITheme.size("caption", 13), Color(UITheme.color("ink_soft"), 0.9)))
	_sheet.open("world_detail", func() -> Control: return body, UI_SHEET.Kind.DRAWER)
func _world_entry(world_id: String) -> Dictionary:
	var found: Dictionary = WorldCatalog.world(world_id)
	if not found.is_empty():
		return found
	var playable: Array = WorldCatalog.playable()
	return playable[0] if not playable.is_empty() else {}

func _open_settings() -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.add_child(UIKit.label("设置", UITheme.size("world_title", 28), true))
	body.add_child(UIKit.label("音量", UITheme.size("section", 20), true))
	var volume: Variant = (ProfileService.data.get("settings", {}) as Dictionary).get("master_volume", 0.8)
	var value := UIKit.label("%d%%" % int(float(volume) * 100.0), UITheme.size("body", 16), false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UIKit.button("−", UIKit.Variant.SECONDARY, func() -> void: _nudge_volume(-0.1, value)))
	row.add_child(value)
	row.add_child(UIKit.button("＋", UIKit.Variant.SECONDARY, func() -> void: _nudge_volume(0.1, value)))
	body.add_child(row)
	var motion_button := UIKit.button("", UIKit.Variant.SECONDARY)
	motion_button.text = "减少动态效果：" + ("开" if UITheme.reduced_motion() else "关")
	motion_button.pressed.connect(func() -> void:
		UITheme.set_reduced_motion(not UITheme.reduced_motion())
		motion_button.text = "减少动态效果：" + ("开" if UITheme.reduced_motion() else "关"))
	body.add_child(motion_button)
	if not is_instance_valid(game):
		body.add_child(UIKit.button("清除内置旅程与档案", UIKit.Variant.TEXT, _confirm_clear_all))
	else:
		body.add_child(UIKit.button("返回暂停菜单", UIKit.Variant.TEXT, func() -> void:
			UIRouter.overlay = "pause"
			_open_pause()))
	_sheet.open("settings", func() -> Control: return body, UI_SHEET.Kind.CENTER)

func _nudge_volume(delta: float, label: Label) -> void:
	var current_volume: float = float(ProfileService.data.get("settings", {}).get("master_volume", 0.8))
	var next_volume: float = clampf(snappedf(current_volume + delta, 0.1), 0.0, 1.0)
	ProfileService.set_volume(next_volume)
	if is_instance_valid(label):
		label.text = "%d%%" % int(next_volume * 100.0)

func _open_about() -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.add_child(UIKit.label("关于洄", UITheme.size("world_title", 28), true))
	body.add_child(UIKit.label("歪比巴卜队 · v0.9", UITheme.size("body", 16), false, true))
	body.add_child(UIKit.rule())
	body.add_child(UIKit.wrap_label("知识内容来自公开科普资料，来源在每张卡片内标注。尚未核对的条目在调试包中显示「待核对」。",
		UITheme.size("caption", 13)))
	var version := UIKit.button("版本 0.9.0", UIKit.Variant.TEXT, func() -> void: _on_version_tapped())
	body.add_child(version)
	if OS.is_debug_build():
		body.add_child(UIKit.button("预览洄归仪式（调试）", UIKit.Variant.SECONDARY, _preview_return))
	_sheet.open("about", func() -> Control: return body)

## 洄归仪式由真实旅程完成事件调用；此处同时提供调试预览入口。
func show_return(world_id := "") -> void:
	if _sheet.is_open():
		_sheet.close()
	_ritual.show_ritual(world_id)
	print("HUI_UI return_ritual world=", world_id, " debug=", OS.is_debug_build())

func _preview_return() -> void:
	_sheet.close()
	show_return(_world_id)

var _version_taps := 0
func _on_version_tapped() -> void:
	_version_taps += 1
	if _version_taps >= int(UITheme.motion("overlay_tap_count", 5)):
		_version_taps = 0
		_perf.toggle()
		toast("性能浮层已" + ("开启" if _perf.visible else "关闭"))

# ---------------------------------------------------------------- journey

func _open_world(world_id: String) -> void:
	_world_id = world_id
	var entry := _world_entry(world_id)
	if String(entry.get("status", "soon")) != "playable":
		toast("这个世界还在准备中")
		return
	UIRouter.open_overlay("world_detail")

func _start_new_journey() -> void:
	if _entering:
		return
	if SaveService.peek_save().status != "missing":
		_confirm_restart()
		return
	_entering = true
	_sheet.close()
	if SaveService.peek_save().status != "missing":
		if not SaveService.clear_save():
			toast(words.save_failed)
			_entering = false
			return
	if not SaveService.new_game():
		toast("存档无法写入")
		_entering = false
		return
	ProfileService.journey_started()
	_enter_world(HUI_TRANSITION.Mode.ENTER)

func _continue_journey() -> void:
	if _entering:
		return
	_entering = true
	_sheet.close()
	if not SaveService.load_game():
		toast("存档无法读取")
		_entering = false
		return
	ProfileService.merge_legacy_facts(WorldState.get_discovered_facts())
	_enter_world(HUI_TRANSITION.Mode.RESUME)

func _enter_world(mode: int) -> void:
	# 封面放大 320ms → 洄纹化开 450ms → 场景就绪即切换。
	# 线程加载与动画并行，动画帧里绝不做同步 load。
	var entry := _world_entry(_world_id)
	var scene_path := String(entry.get("entry_scene", ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		toast("这个世界还没有入口场景")
		_entering = false
		return
	var err: int = ResourceLoader.load_threaded_request(scene_path)
	if err != OK:
		toast("世界载入失败")
		_entering = false
		return
	_sheet.close()
	var cover := _cover_overlay(entry)
	if is_instance_valid(_transition):
		_chrome.move_child(cover, _transition.get_index())
	await _zoom_in(cover)
	_transition.play(mode)
	await _transition.finished
	var started := Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(scene_path) != ResourceLoader.THREAD_LOAD_LOADED:
		var state_code: int = ResourceLoader.load_threaded_get_status(scene_path)
		if state_code == ResourceLoader.THREAD_LOAD_FAILED or state_code == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			toast("世界载入失败")
			cover.queue_free()
			_entering = false
			return
		await get_tree().process_frame
		if Time.get_ticks_msec() - started > 8000:
			toast("世界载入超时")
			cover.queue_free()
			_entering = false
			return
	var packed: PackedScene = ResourceLoader.load_threaded_get(scene_path)
	_free_game()
	_page_host.visible = false
	_nav.visible = false
	var instantiate_start := Time.get_ticks_usec()
	game = packed.instantiate()
	_last_instantiate_ms = float(Time.get_ticks_usec() - instantiate_start) / 1000.0
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	_game_host.add_child(game)
	MusicService.silence()
	if is_instance_valid(cover):
		cover.queue_free()
	if is_instance_valid(_pause_button):
		_pause_button.visible = true
		_on_resize()
	UIRouter.game_active = true
	paused = false
	get_tree().paused = false
	_entering = false
	print("HUI_UI world_entered id=", _world_id, " act=", WorldState.get_act(), " instantiate_ms=", "%0.1f" % _last_instantiate_ms)

func _cover_overlay(entry: Dictionary) -> Control:
	var cover := Panel.new()
	cover.name = "WorldCover"
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.add_theme_stylebox_override("panel", UITheme.flat_box(WorldCatalog.theme_of(entry), "sm"))
	_chrome.add_child(cover)
	var cover_path := String(entry.get("cover", ""))
	if not cover_path.is_empty() and ResourceLoader.exists(cover_path):
		var tex := TextureRect.new()
		tex.texture = load(cover_path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		cover.add_child(tex)
	var glyph := UIKit.label(String(entry.get("name", "")), 72, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	cover.add_child(glyph)
	cover.set_meta("label", glyph)
	glyph.modulate = Color(1, 1, 1, 0.0)
	return cover

func _zoom_in(cover: Control) -> void:
	if not is_instance_valid(cover):
		return
	var span := UITheme.seconds("enter_cover_ms", 0.32)
	cover.modulate = Color(1, 1, 1, 0.0)
	cover.pivot_offset = cover.size * 0.5
	cover.scale = Vector2.ONE * 0.62
	var tw := UITheme.ease_in_out(create_tween().set_parallel(true))
	tw.tween_property(cover, "modulate:a", 1.0, span)
	tw.tween_property(cover, "scale", Vector2.ONE, span)
	var label: Control = cover.get_meta("label", null)
	if is_instance_valid(label):
		tw.tween_property(label, "modulate:a", 1.0, span * 0.8)
	await tw.finished
func _free_game() -> void:
	if not is_instance_valid(game):
		game = null
		return
	_game_host.remove_child(game)
	game.queue_free()
	game = null

func _exit_world(mode: int) -> void:
	MusicService.play_theme("navigation")
	get_tree().paused = false
	paused = false
	UIRouter.game_active = false
	if is_instance_valid(_pause_button):
		_pause_button.visible = false
	_transition.play(mode)
	_free_game()
	_page_host.visible = true
	_nav.visible = true
	UIRouter.reset_to_world()
	pages["world"].open_catalog()
	pages["world"].refresh()
	_show_page("world", "")
	print("HUI_UI_BOOT viewport=", get_viewport_rect().size, " screen=", DisplayServer.screen_get_size(), " renderer=", RenderingServer.get_video_adapter_name(), " debug=", OS.is_debug_build())


func pause_game() -> void:
	if not is_instance_valid(game) or paused:
		return
	paused = true
	get_tree().paused = true
	UIRouter.open_overlay("pause")

func _open_pause() -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	var title := UIKit.label("暂停", UITheme.size("world_title", 28), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var journey_label: String = game.session.spec.name if game.has_method("save_journey") else "一只狐狸 · 第 %d 幕" % WorldState.get_act()
	var progress := UIKit.label(journey_label, UITheme.size("caption", 13), false, true)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(progress)
	_pause_status = UIKit.wrap_label("返回前会保存当前旅程。", UITheme.size("caption", 13), UITheme.color("ink_soft"))
	_pause_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_pause_status)
	body.add_child(UIKit.button("继续游戏", UIKit.Variant.PRIMARY, _resume))
	body.add_child(UIKit.button("保存并返回万物", UIKit.Variant.SECONDARY, _return_home))
	body.add_child(UIKit.button("设置", UIKit.Variant.SECONDARY, func() -> void:
		UIRouter.overlay = "settings"
		_open_settings()))
	if not game.has_method("save_journey"):
		body.add_child(UIKit.button("重新开始", UIKit.Variant.TEXT, _confirm_restart))
	_sheet.open("pause", func() -> Control: return body, UI_SHEET.Kind.CENTER)

func _resume() -> void:
	if _sheet.is_open():
		_sheet.close()
	else:
		paused = false
		get_tree().paused = false

func _return_home() -> void:
	if is_instance_valid(game) and game.has_method("save_journey"):
		if not game.save_journey():
			toast("旅程保存失败，已保留原文件。请继续游戏或重试。")
			return
		_sheet.close()
		_exit_world(HUI_TRANSITION.Mode.EXIT)
		UIRouter.go("create")
		pages["create"]._refresh_generation()
		return
	if not SaveService.save_game() or (not ProfileService.read_only and not ProfileService.save_profile()):
		toast(words.save_failed)
		if is_instance_valid(_pause_status):
			_pause_status.text = "保存未完成，仍停留在当前游戏。请重试或继续游戏。"
		return
	_sheet.close()
	get_tree().paused = false
	_exit_world(HUI_TRANSITION.Mode.EXIT)

func _confirm_restart() -> void:
	_sheet.open("confirm_restart", func() -> Control: return _confirm_body(
		UITheme.copy("重新开始这段生命？"), "当前旅程的进度会被清除，个人档案与已收集的知识会保留。", UITheme.copy("重新开始"), _do_restart), UI_SHEET.Kind.CENTER)

## 清除全部数据必须两次确认，且明确提示会删除知识卡片与手记。
func _confirm_clear_all() -> void:
	_sheet.open("confirm_clear_1", func() -> Control: return _confirm_body(
		"清除内置旅程与档案？", "会清除个人档案、知识卡片、手记和内置旅程。本地创作的世界文件会保留。", "继续", _confirm_clear_all_second), UI_SHEET.Kind.CENTER)

func _confirm_clear_all_second() -> void:
	_sheet.open("confirm_clear_2", func() -> Control: return _confirm_body(
		"真的清除？", "确认清除上述档案内容？本地创作的世界文件不在本次清除范围内。", "确认清除", _do_clear_all), UI_SHEET.Kind.CENTER)

func _confirm_body(title: String, text: String, action_text: String, action: Callable) -> Control:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.add_child(UIKit.label(title, UITheme.size("world_title", 28), true))
	body.add_child(UIKit.wrap_label(text, UITheme.size("body", 16)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UIKit.button("取消", UIKit.Variant.SECONDARY, func() -> void:
		if is_instance_valid(game) and paused:
			UIRouter.overlay = "pause"
			_open_pause()
		else:
			_sheet.close()))
	row.add_child(UIKit.button(action_text, UIKit.Variant.PRIMARY, action))
	body.add_child(row)
	return body

func _do_restart() -> void:
	_sheet.close()
	if not SaveService.clear_save() or not SaveService.new_game():
		toast(words.save_failed)
		return
	ProfileService.journey_started()
	_free_game()
	_enter_world(HUI_TRANSITION.Mode.ENTER)

func _do_clear_all() -> void:
	var result: Dictionary = ProfileService.clear_all(SaveService.save_path)
	_sheet.close()
	toast("已清除内置旅程与档案" if String(result.get("status", "")) == "ok" else "清除未完成")
	for child in pages["profile"].content.get_children():
		pages["profile"].content.remove_child(child)
		child.queue_free()
	pages["profile"].build()
	_show_page("profile", current)

func _on_quit_requested() -> void:
	_sheet.open("quit", func() -> Control: return _confirm_body(
		"离开洄？", "已保存的旅程会保留，下次可以继续。", "退出", func() -> void: get_tree().quit()), UI_SHEET.Kind.CENTER)
	UIRouter.overlay = "quit"

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			# 切后台：停止计时与渲染逻辑，游戏自动暂停，回来由玩家继续
			_focused = false
			_last_frame_usec = 0
			_perf_window.clear()
			if is_instance_valid(_perf):
				_perf.flush()
			if is_instance_valid(game) and not paused:
				pause_game()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focused = true
			_last_frame_usec = 0
		NOTIFICATION_WM_CLOSE_REQUEST:
			if is_instance_valid(_perf):
				_perf.flush()

# ---------------------------------------------------------------- frame loop

## 前台未暂停才累计游戏时长（5 秒一并写入档案）；同时每 5 秒打印一次帧况，
## 供真机验收用（打包为 debug APK，正式包不会看到这条日志）。
var _perf_window: Array[float] = []
var _last_frame_usec := 0

func _process(delta: float) -> void:
	if not _focused:
		return
	var tick := Time.get_ticks_usec()
	if _last_frame_usec > 0:
		_perf_window.append(float(tick - _last_frame_usec) / 1000.0)
	_last_frame_usec = tick
	if is_instance_valid(game) and not paused and (game.has_method("save_journey") or not game.chapter.sequence.active):
		ProfileService.add_play_seconds(delta)
	_play_seconds += delta
	if _perf_window.size() > 600:
		_perf_window.remove_at(0)
	if _play_seconds < 5.0:
		return
	_play_seconds = 0.0
	if ProfileService.dirty and not ProfileService.read_only:
		ProfileService.save_profile()
	if _perf_window.is_empty():
		return
	var sorted := _perf_window.duplicate()
	sorted.sort()
	var total := 0.0
	for value in _perf_window:
		total += value
	print("HUI_UI_PERF page=%s fps=%.2f p95_ms=%.2f max_ms=%.2f frames=%d" % [
		current, 1000.0 / maxf(0.1, total / float(_perf_window.size())),
		sorted[mini(int(float(sorted.size()) * 0.95), sorted.size() - 1)],
		sorted[sorted.size() - 1], _perf_window.size()])

func _open_ask_hui() -> void:
	UIRouter.overlay = "ask_hui"
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",16)
	body.add_child(UIKit.label("问洄",30,true))
	body.add_child(UIKit.wrap_label("陪你整理愿望。对话功能还在准备中。",18))
	body.add_child(UIKit.button("关闭",UIKit.Variant.TEXT,func() -> void:_sheet.close()))
	_sheet.open("ask_hui",func() -> Control:return body,UI_SHEET.Kind.CENTER)

func _open_creation_menu(spec: Dictionary) -> void:
	UIRouter.overlay = "creation_menu"
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	body.add_child(UIKit.label(spec.get("name","创生"),28,true))
	if spec.is_empty():
		var example := UIKit.button("体验示例",UIKit.Variant.SECONDARY,func() -> void:
			WorldEngine.example()
			_sheet.close())
		example.disabled = WorldEngine.generator.busy
		body.add_child(example)
	else:
		body.add_child(UIKit.label("来源：示例" if spec.provenance.source == "offline_example" else "来源：AI 创作",14,false,true))
		body.add_child(UIKit.wrap_label(spec.identity.wish,17))
		body.add_child(UIKit.button("再创作",UIKit.Variant.SECONDARY,func() -> void:
			_sheet.close()
			pages["create"]._edit_wish(spec)))
		var saved := WorldEngine.load_session(spec)
		if saved != null and saved.completed:
			body.add_child(UIKit.button("重新体验",UIKit.Variant.SECONDARY,func() -> void:
				_sheet.close()
				_enter_generated(spec,true)))
		if not FileAccess.file_exists(WorldEngine.path_for(spec.id)):
			body.add_child(UIKit.button("保存创作",UIKit.Variant.SECONDARY,func() -> void:
				toast("已保存" if WorldEngine.keep_world(spec) else "保存失败，原文件已保留。")
				pages["create"]._refresh_generation()
				_sheet.close()))
	_sheet.open("creation_menu",func() -> Control:return body,UI_SHEET.Kind.CENTER)

func _enter_generated(spec: Dictionary, fresh := false) -> void:
	if _entering or is_instance_valid(game):return
	var session := WorldEngine.load_session(spec)
	if session == null:
		toast("旅程文件无法读取，原文件已保留。")
		return
	if fresh:
		session = HUIWorldSession.new()
		if not session.configure(spec):return
	if session.completed:
		UIRouter.go("journal")
		toast("这段生命已洄归，可在手记中重温。")
		return
	if not WorldEngine.save_session(session):
		toast("无法安全保存旅程，暂未进入。")
		return
	_free_game()
	_page_host.visible = false
	_nav.visible = false
	game = preload("res://scripts/ai/generated_forest.gd").create(session)
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	_game_host.add_child(game)
	game.journey_finished.connect(func() -> void:
		_exit_world(HUI_TRANSITION.Mode.EXIT)
		show_return("fox"))
	_pause_button.visible = true
	_on_resize()
	UIRouter.game_active = true
	paused = false
	get_tree().paused = false
	MusicService.silence()
