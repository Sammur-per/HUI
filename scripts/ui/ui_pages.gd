extends RefCounted

## The five navigation pages. Each has its own visual centre (spec §2), all built
## once from tokens and data — never re-instantiated on switch.

# ------------------------------------------------------------------ 世界
class WorldPage extends UIPage:
	signal open_world(world_id: String)
	signal continue_journey
	signal title_mode_changed(active: bool)
	signal settings_requested
	signal entrance_requested

	var hero: PanelContainer
	var _hint: Label
	var _carousel: HBoxContainer
	var _hero_button: Button
	var _hero_stat: Label
	var search: LineEdit
	var filters: HBoxContainer
	var _category_scroll: ScrollContainer
	var landing: HBoxContainer
	var library: VBoxContainer
	var catalog_open := false
	var category := "全部"
	var visible_world_ids: Array[String] = []
	var _empty_results: Label
	var _recent_label: Label
	var _has_recent := false
	var _title_continue: Button
	var _title_progress: Label
	var _search_entry: Button
	var _search_back: Button
	var _view_tween: Tween
	var _searching := false

	func _init() -> void:
		page_id = "world"
		title = UITheme.copy("世界")

	func build() -> void:
		var words := HomeData.text()
		search = LineEdit.new()
		search.placeholder_text = words.world_search
		search.clear_button_enabled = true
		search.custom_minimum_size = Vector2(0, UITheme.space("touch", 48) + 8)
		search.add_theme_font_size_override("font_size", UITheme.size("body", 16) + 2)
		search.focus_entered.connect(_open_search)
		search.text_changed.connect(func(_query: String) -> void: _apply_filters())
		search.hide()
		content.add_child(search)
		_search_entry = UIKit.button("⌕  " + words.world_search, UIKit.Variant.SECONDARY, _open_search)
		_search_entry.hide()
		content.add_child(_search_entry)
		_search_back = UIKit.button("← 返回万物", UIKit.Variant.TEXT, _close_search)
		_search_back.hide()
		_search_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		content.add_child(_search_back)
		_category_scroll = ScrollContainer.new()
		_category_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_category_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_category_scroll.custom_minimum_size.y = UITheme.space("touch", 48) + 8
		_category_scroll.hide()
		content.add_child(_category_scroll)
		filters = HBoxContainer.new()
		filters.add_theme_constant_override("separation", 8)
		for item in words.world_categories:
			var key := String(item)
			var button := UIKit.button(key, UIKit.Variant.SECONDARY, _choose_category.bind(key))
			button.set_meta("category", key)
			filters.add_child(button)
		filters.hide()
		_category_scroll.hide()
		_category_scroll.add_child(filters)
		landing = HBoxContainer.new()
		landing.name = "TitleLanding"
		landing.custom_minimum_size.y = 590
		landing.add_theme_constant_override("separation", 32)
		var intro := VBoxContainer.new()
		intro.custom_minimum_size.x = 400
		intro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		intro.add_theme_constant_override("separation", 18)
		var eyebrow := UIKit.label("H U I    /    万 物 之 旅", UITheme.size("caption", 16), false)
		intro.add_child(eyebrow)
		intro.add_child(UIKit.label("洄", 86, true))
		intro.add_child(UIKit.rule(Color(UITheme.color("moss"), 0.5)))
		intro.add_child(UIKit.label("历万物之生，\n见天地之广。", 36, true))
		intro.add_child(UIKit.label("世界，从此处开始。", UITheme.size("body", 19), false))
		_title_progress = UIKit.label("", UITheme.size("caption", 13), false, true)
		_title_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		intro.add_child(_title_progress)
		_title_continue = UIKit.button("继续旅程", UIKit.Variant.PRIMARY, func() -> void: continue_journey.emit())
		_title_continue.custom_minimum_size.x = 300
		_title_continue.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		intro.add_child(_title_continue)
		var explore := UIKit.button(words.world_explore + "  →", UIKit.Variant.SECONDARY if SaveService.peek_save().ok else UIKit.Variant.PRIMARY, open_catalog)
		explore.custom_minimum_size.x = 300
		explore.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		intro.add_child(explore)
		var settings := UIKit.button("设置", UIKit.Variant.TEXT, func() -> void: settings_requested.emit())
		settings.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		intro.add_child(settings)
		landing.add_child(intro)
		var portal := PortalArt.new()
		portal.custom_minimum_size = Vector2(420, 530)
		portal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portal.size_flags_vertical = Control.SIZE_EXPAND_FILL
		portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		landing.add_child(portal)
		content.add_child(landing)
		library = VBoxContainer.new()
		library.add_theme_constant_override("separation", 14)
		var back := UIKit.button("← " + words.world_library_back, UIKit.Variant.TEXT, back_to_landing)
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		library.add_child(back)
		_recent_label = UIKit.label(words.world_recent, UITheme.size("section", 20), true)
		library.add_child(_recent_label)
		hero = _build_hero()
		library.add_child(hero)
		_hint = UIKit.label(words.world_no_recent, UITheme.size("body", 16), false, true)
		library.add_child(_hint)
		library.add_child(UIKit.label(words.world_builtin, UITheme.size("section", 20), true))
		var shelf := ScrollContainer.new()
		shelf.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		shelf.custom_minimum_size = Vector2(0, 345)
		_carousel = HBoxContainer.new()
		_carousel.add_theme_constant_override("separation", 14)
		shelf.add_child(_carousel)
		library.add_child(shelf)
		_empty_results = UIKit.label("", UITheme.size("body", 16), false)
		library.add_child(_empty_results)
		content.add_child(library)
		library.hide()
		refresh()

	func _reveal(node: Control) -> void:
		if _view_tween != null and _view_tween.is_valid():
			_view_tween.kill()
		node.modulate.a = 0.0
		_view_tween = UITheme.ease_in_out(create_tween())
		_view_tween.tween_property(node, "modulate:a", 1.0, UITheme.seconds("nav_ms", 0.22))

	func open_catalog() -> void:
		if catalog_open:
			return
		catalog_open = true
		landing.hide()
		library.show()
		_search_entry.show()
		scroll.scroll_vertical = 0
		title_mode_changed.emit(false)
		_reveal(library)

	func _open_search() -> void:
		open_catalog()
		if _searching:
			return
		_searching = true
		_search_entry.hide()
		search.show()
		_search_back.show()
		filters.show()
		_category_scroll.show()
		_set_category(category)
		# Search starts with categories. Only tapping the input summons the keyboard.
		search.release_focus()

	func _close_search() -> void:
		_searching = false
		search.text = ""
		_set_category("全部")
		search.release_focus()
		search.hide()
		_search_back.hide()
		filters.hide()
		_category_scroll.hide()
		_search_entry.show()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()
		_reveal(library)

	func _choose_category(value: String) -> void:
		_set_category(value)
		search.release_focus()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()

	func _set_category(value: String) -> void:
		category = value
		_apply_filters()
		for child in filters.get_children():
			child.modulate.a = 1.0 if child.get_meta("category") == value else 0.9
			var style: StyleBoxFlat = child.get_theme_stylebox("normal").duplicate()
			style.bg_color = UITheme.color("selected") if child.get_meta("category") == value else UITheme.color("paper_light")
			child.add_theme_stylebox_override("normal", style)

	func _apply_filters() -> void:
		if not is_instance_valid(_carousel):
			return
		visible_world_ids.clear()
		var query := search.text.strip_edges().to_lower()
		for card in _carousel.get_children():
			var entry: Dictionary = card.get_meta("world_entry", {})
			var haystack := (String(entry.get("name", "")) + " " + String(entry.get("subtitle", ""))).to_lower()
			card.visible = (category == "全部" or entry.get("tag") == category) and (query.is_empty() or haystack.contains(query))
			if card.visible:
				visible_world_ids.append(String(entry.get("id")))
		_empty_results.visible = visible_world_ids.is_empty()
		_empty_results.text = HomeData.text().world_empty_search if query.is_empty() else HomeData.text().world_no_match
		var browsing := category == "全部" and query.is_empty()
		hero.visible = browsing and _has_recent
		_recent_label.visible = browsing and _has_recent
		_hint.visible = browsing and not _has_recent

	func back_to_landing() -> bool:
		if _searching:
			_close_search()
			return true
		if not catalog_open:
			return false
		if get_tree().root.has_meta("hui_current_flow"):
			entrance_requested.emit()
			return true
		catalog_open = false
		category = "全部"
		search.text = ""
		search.release_focus()
		filters.hide()
		_category_scroll.hide()
		library.hide()
		landing.show()
		search.hide()
		_search_entry.hide()
		_search_back.hide()
		title_mode_changed.emit(true)
		_reveal(landing)
		scroll.scroll_vertical = 0
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()
		return true

	func _build_hero() -> PanelContainer:
		var card := UIKit.card(UITheme.color("paper_light"))
		card.custom_minimum_size = Vector2(0, 200)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		var cover := Panel.new()
		cover.custom_minimum_size = Vector2(264, 140)
		cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cover.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.world_color("fox"), "md"))
		var fox := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://assets/fox/fox_sheet.png")
		atlas.region = Rect2(0, 0, atlas.atlas.get_width() / 2.0, atlas.atlas.get_height() / 2.0)
		fox.texture = atlas
		fox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fox.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(fox)
		row.add_child(cover)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 8)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UIKit.label(UITheme.copy("林间初醒 · 动物篇 / 幼狐"), UITheme.size("world_title", 28), true))
		info.add_child(UIKit.label("天黑之前，带一点吃的回去。", UITheme.size("body", 16), false, true))
		_hero_stat = UIKit.label("", UITheme.size("caption", 13), false, true)
		_hero_stat.name = "Stat"
		info.add_child(_hero_stat)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 10)
		var go := UIKit.button(UITheme.copy("继续旅程"), UIKit.Variant.PRIMARY, func() -> void:
			if SaveService.peek_save().ok:
				continue_journey.emit()
			else:
				open_world.emit("fox"))
		_hero_button = go
		go.custom_minimum_size = Vector2(190, UITheme.space("touch", 48))
		actions.add_child(go)
		info.add_child(actions)
		row.add_child(info)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 22)
		margin.add_child(row)
		card.add_child(margin)
		return card

	func refresh() -> void:
		if not is_instance_valid(_carousel):
			return
		for child in _carousel.get_children():
			_carousel.remove_child(child)
			child.queue_free()
		var worlds: Array = WorldCatalog.load_all()
		var cards: Array = []
		for entry in worlds:
			if not (entry is Dictionary):
				continue
			cards.append(_world_card(entry))
		for card in cards:
			_carousel.add_child(card)
		stagger(cards)
		var peek: Dictionary = SaveService.peek_save()
		var live: bool = bool(peek.get("ok", false))
		_has_recent = live
		_title_progress.visible = live or peek.get("status") in ["future", "corrupt"]
		_title_continue.visible = live
		_title_continue.disabled = not live
		_title_progress.text = "一只狐狸 · 第 %d 幕" % int(peek.state.act) if live else "世界，从此处开始。"
		if peek.get("status") in ["future", "corrupt"]:
			_title_progress.text = HomeData.text().save_future_title if peek.status == "future" else HomeData.text().save_unreadable
		if is_instance_valid(hero):
			hero.visible = live
			_recent_label.visible = live
		if is_instance_valid(_hint):
			_hint.visible = not live
		if is_instance_valid(_hero_button):
			_hero_button.text = UITheme.copy("继续旅程") if live else HomeData.text().start
			_hero_button.disabled = peek.get("status") == "future"
		if is_instance_valid(_hero_stat):
			_hero_stat.text = "未完之生 · 第 %d 幕" % int(peek.state.act) if live else "未历之生 · 从万物开始。"
			if peek.get("status") in ["future", "corrupt"]:
				_hero_stat.text = HomeData.text().save_future_title if peek.status == "future" else HomeData.text().save_unreadable
		_apply_filters()

	func _world_card(entry: Dictionary) -> Control:
		var world_id := String(entry.get("id", ""))
		var card := UIKit.card(UITheme.color("paper"))
		card.set_meta("world_entry", entry)
		card.custom_minimum_size = Vector2(maxf(350, (content.custom_minimum_size.x - 14) * 0.5), 320)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		var cover := Panel.new()
		cover.custom_minimum_size = Vector2(0, 160)
		cover.add_theme_stylebox_override("panel", UITheme.flat_box(WorldCatalog.theme_of(entry), "md"))
		var art := preload("res://scripts/ui/world_cover.gd").new()
		art.entry = entry
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cover.add_child(art)
		box.add_child(cover)
		box.add_child(UIKit.label(String(entry.get("name", "")), UITheme.size("body", 16) + 2, true))
		box.add_child(UIKit.wrap_label(String(entry.get("subtitle", "")), UITheme.size("caption", 16), UITheme.color("ink_soft")))
		var status := String(entry.get("status", "soon"))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(UIKit.chip(String(entry.get("tag", "动物")), Color(WorldCatalog.theme_of(entry), 0.20)))
		var status_text := WorldCatalog.status_text(status)
		line.add_child(UIKit.label(status_text, UITheme.size("caption", 13), false, true))
		box.add_child(line)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 12)
		margin.add_child(box)
		card.add_child(margin)
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.set_anchors_preset(Control.PRESET_FULL_RECT)
		var empty := StyleBoxEmpty.new()
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			hit.add_theme_stylebox_override(state_name, empty)
		hit.pressed.connect(func() -> void: open_world.emit(world_id))
		card.add_child(hit)
		return card

# ------------------------------------------------------------------ 创作
class CreatePage extends UIPage:
	signal soon_requested
	signal ask_hui_requested
	signal enter_generated(spec: Dictionary)
	signal replay_generated(spec: Dictionary)
	signal menu_requested(spec: Dictionary)
	var _prompt: LineEdit
	var _message: Label
	var _generate: Button
	var _result: GridContainer
	var _empty: Control

	func _init() -> void:
		page_id = "create"
		title = "创生"

	func build() -> void:
		content.add_theme_constant_override("separation",18)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation",12)
		var heading := UIKit.label("创生",40,true)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(heading)
		var ripple := preload("res://scripts/ui/brand_ripple.gd").new()
		ripple.custom_minimum_size = Vector2(100,58)
		ripple.modulate.a = 0.20
		head.add_child(ripple)
		head.add_child(UIKit.button("问洄",UIKit.Variant.TEXT,func() -> void:ask_hui_requested.emit()))
		var more := UIKit.button("···",UIKit.Variant.TEXT,func() -> void:menu_requested.emit({}))
		more.custom_minimum_size = Vector2(48,48)
		more.tooltip_text = "更多"
		head.add_child(more)
		content.add_child(head)
		var input_row := HBoxContainer.new()
		input_row.add_theme_constant_override("separation",14)
		_prompt = LineEdit.new()
		_prompt.placeholder_text = "这一次，你想成为……"
		_prompt.max_length = 500
		_prompt.custom_minimum_size.y = 64
		_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_prompt.add_theme_font_size_override("font_size",22)
		_prompt.text_submitted.connect(func(_text: String) -> void:_request())
		input_row.add_child(_prompt)
		_generate = UIKit.button("生成体验",UIKit.Variant.PRIMARY,_request)
		_generate.custom_minimum_size = Vector2(164,64)
		input_row.add_child(_generate)
		content.add_child(input_row)
		var feedback := HBoxContainer.new()
		feedback.add_theme_constant_override("separation",20)
		feedback.add_child(UIKit.label("现支持：狐狸",14,false,true))
		_message = UIKit.label("",16,false)
		_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		feedback.add_child(_message)
		content.add_child(feedback)
		content.add_child(UIKit.label("我的创作",24,true))
		_result = GridContainer.new()
		_result.columns = 2
		_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_result.add_theme_constant_override("h_separation",16)
		_result.add_theme_constant_override("v_separation",16)
		content.add_child(_result)
		_empty = UIKit.empty_state("愿望还未落纸","")
		_empty.custom_minimum_size.y = 120
		content.add_child(_empty)
		get_viewport().size_changed.connect(_fit_cards)
		WorldEngine.generation_changed.connect(_refresh_generation)
		_refresh_generation()

	func _fit_cards() -> void:
		if is_instance_valid(_result):_result.columns = 2 if content.custom_minimum_size.x >= 850 else 1

	func _request() -> void:
		if WorldEngine.generator.busy:return
		if _prompt.text.strip_edges().is_empty():
			_message.text = "先写下一句愿望。"
			_prompt.grab_focus()
			return
		_prompt.release_focus()
		DisplayServer.virtual_keyboard_hide()
		WorldEngine.generate(_prompt.text)
		_refresh_generation()

	func _refresh_generation() -> void:
		_generate.disabled = WorldEngine.generator.busy
		_generate.text = "生成中…" if _generate.disabled else "生成体验"
		var message: String = WorldEngine.message
		_message.text = ""
		if _generate.disabled:_message.text = "正在生成……"
		elif "保存失败" in message:_message.text = "暂未保存，请重试。"
		elif message.begins_with("生成未完成"):
			_message.text = "这次没能生成，请稍后重试。"
			if "unsupported_identity" in message or "仅支持" in message or "无法将" in message:_message.text = "这种体验还在准备中。"
		elif "生成完成" in message:_message.text = "体验已准备好"
		elif not WorldEngine.latest.is_empty() and WorldEngine.latest.provenance.source == "offline_example":_message.text = "示例已准备好"
		for child in _result.get_children():
			_result.remove_child(child);child.queue_free()
		if not WorldEngine.latest.is_empty():_add_world(WorldEngine.latest)
		for spec in WorldEngine.library():
			if spec.id != WorldEngine.latest.get("id",""):_add_world(spec)
		_empty.visible = _result.get_child_count() == 0
		_fit_cards()

	func _add_world(spec: Dictionary) -> void:
		var saved := WorldEngine.load_session(spec)
		var state := "未开始"
		var action := "进入 →"
		if saved != null and saved.completed:state = "已洄归";action = "手记 →"
		elif saved != null and (saved.elapsed_seconds > 0 or not saved.actions.is_empty()):state = "进行中";action = "继续 →"
		if spec.provenance.source == "offline_example":state = "示例 · " + state
		var card := Button.new()
		card.custom_minimum_size = Vector2(0,164)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for name in ["normal","hover","pressed","focus"]:
			card.add_theme_stylebox_override(name,UITheme.flat_box(UITheme.color("selected") if name == "pressed" else UITheme.color("paper_light"),"lg",1,UITheme.color("moss") if name in ["hover","focus"] else UITheme.color("line")))
		card.pressed.connect(func() -> void:enter_generated.emit(spec))
		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,16)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",16)
		var cover := preload("res://scripts/ui/world_cover.gd").new()
		cover.entry = {"id":"fox"}
		cover.custom_minimum_size = Vector2(108,124)
		row.add_child(cover)
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation",8)
		var name_label := UIKit.label(spec.name,26,true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(name_label)
		text.add_child(UIKit.label(state,14,false,true))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(spacer)
		text.add_child(UIKit.label(action,17,true))
		row.add_child(text)
		var menu := UIKit.button("···",UIKit.Variant.TEXT,func() -> void:menu_requested.emit(spec))
		menu.custom_minimum_size = Vector2(48,48)
		menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		menu.tooltip_text = "体验详情与更多"
		row.add_child(menu)
		margin.add_child(row)
		card.add_child(margin)
		_result.add_child(card)

	func _edit_wish(spec: Dictionary) -> void:
		_prompt.text = ("我想成为"+spec.identity.object+"，"+spec.identity.wish).left(500)
		_prompt.grab_focus()
		_prompt.caret_column = _prompt.text.length()
		scroll.scroll_vertical = 0
		_message.text = "编辑后，点击生成体验。"

# ------------------------------------------------------------------ 图鉴
class CodexPage extends UIPage:
	signal open_fact(fact_id: String)

	func _init() -> void:
		page_id = "codex"
		title = "图鉴"

	func build() -> void:
		var facts: Array = FactsData.load_all().get("facts", [])
		var found := 0
		for fact in facts:
			if ProfileService.collected(String((fact as Dictionary).get("id", ""))):
				found += 1
		var head := HBoxContainer.new()
		var left := UIKit.label("万物图鉴", UITheme.size("page_title", 34), true)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(left)
		head.add_child(UIKit.label("%d / %d" % [found, facts.size()], UITheme.size("section", 20), false, true))
		content.add_child(head)

		# 按世界分组：世界名 + 该世界的收集进度
		var by_world: Dictionary = {}
		for fact in facts:
			var world_id: String = WorldCatalog.canonical_id(String((fact as Dictionary).get("world_id", "")))
			if not by_world.has(world_id):
				by_world[world_id] = []
			(by_world[world_id] as Array).append(fact)
		for world_id in by_world:
			var meta: Dictionary = WorldCatalog.world(String(world_id))
			var group: Array = by_world[world_id]
			var got := 0
			for fact in group:
				if ProfileService.collected(String((fact as Dictionary).get("id", ""))):
					got += 1
			var header := HBoxContainer.new()
			header.add_theme_constant_override("separation", 10)
			var name_label := UIKit.label(String(meta.get("name", "未归属世界")), UITheme.size("section", 20), true)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			header.add_child(name_label)
			if not meta.is_empty():
				header.add_child(UIKit.chip(String(meta.get("tag", "")), Color(WorldCatalog.theme_of(meta), 0.20)))
			header.add_child(UIKit.label("%d / %d" % [got, group.size()], UITheme.size("caption", 13), false, true))
			content.add_child(header)
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 14)
			grid.add_theme_constant_override("v_separation", 14)
			for fact in group:
				grid.add_child(_tile(fact))
			content.add_child(grid)

	func _tile(fact: Dictionary) -> Control:
		var fact_id := String(fact.get("id", ""))
		var known: bool = ProfileService.collected(fact_id)
		var card := UIKit.card(UITheme.color("paper_light"))
		card.custom_minimum_size = Vector2(236, 148)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		var art := Panel.new()
		art.custom_minimum_size = Vector2(0, 74)
		art.add_theme_stylebox_override("panel", UITheme.flat_box(
			UITheme.color("selected") if known else Color(UITheme.color("ink"), 0.10), "sm"))
		var glyph := UIKit.label(String(fact.get("title", "?")).substr(0, 1) if known else "？", 30, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.add_theme_color_override("font_color", Color(UITheme.color("ink"), 0.85 if known else 0.35))
		art.add_child(glyph)
		box.add_child(art)
		box.add_child(UIKit.label(String(fact.get("title", "")) if known else "未发现", UITheme.size("body", 16), true))
		var sub := String(fact.get("hint", "")) if not known else "第 %d 幕 · 已收集" % int(fact.get("act", 1))
		box.add_child(UIKit.label(sub, UITheme.size("caption", 13), false, true))
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 12)
		margin.add_child(box)
		card.add_child(margin)
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.set_anchors_preset(Control.PRESET_FULL_RECT)
		var empty := StyleBoxEmpty.new()
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			hit.add_theme_stylebox_override(state_name, empty)
		hit.pressed.connect(func() -> void: open_fact.emit(fact_id))
		card.add_child(hit)
		return card
# ------------------------------------------------------------------ 手记
class JournalPage extends UIPage:
	signal open_journal(journal_id: String)

	func _init() -> void:
		page_id = "journal"
		title = "手记"

	func build() -> void:
		var head := VBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(UIKit.label("洄归手记", UITheme.size("page_title", 34), true))
		head.add_child(UIKit.label(UITheme.copy("每一段生命，都值得被记住。"), UITheme.size("body", 16), false, true))
		content.add_child(head)
		var journals: Array = ProfileService.data.get("journals", [])
		if journals.is_empty():
			var empty := UIKit.empty_state(UITheme.copy("故事尚未落笔"), "走完一段生命，它会出现在这里。")
			empty.custom_minimum_size = Vector2(0, 220)
			content.add_child(empty)
			return
		for entry in journals:
			if not (entry is Dictionary):
				continue
			var card := UIKit.card(UITheme.color("paper_light"))
			var inner := VBoxContainer.new()
			inner.add_theme_constant_override("separation", 6)
			inner.add_child(UIKit.label(String(entry.get("title", "")), UITheme.size("section", 20), true))
			inner.add_child(UIKit.label("%s · %s" % [String(entry.get("date", "")), String(entry.get("world_id", ""))], UITheme.size("caption", 13), false, true))
			inner.add_child(UIKit.label(String(entry.get("closing_line", "")), UITheme.size("body", 16), false, true))
			var margin := MarginContainer.new()
			for side in ["left", "right", "top", "bottom"]:
				margin.add_theme_constant_override("margin_" + side, 18)
			margin.add_child(inner)
			card.add_child(margin)
			var hit := Button.new()
			hit.flat = true
			hit.focus_mode = Control.FOCUS_NONE
			hit.set_anchors_preset(Control.PRESET_FULL_RECT)
			var empty := StyleBoxEmpty.new()
			for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
				hit.add_theme_stylebox_override(state_name, empty)
			var index: int = journals.find(entry)
			hit.pressed.connect(func() -> void: open_journal.emit(index))
			card.add_child(hit)
			content.add_child(card)

# ------------------------------------------------------------------ 我的
class ProfilePage extends UIPage:
	signal open_settings
	signal open_about

	const AVATARS := ["paw", "leaf", "ripple", "acorn", "moon", "star"]
	const AVATAR_GLYPH := {"paw": "爪", "leaf": "叶", "ripple": "水", "acorn": "果", "moon": "月", "star": "星"}

	var _name_edit: LineEdit
	var _avatar_row: HBoxContainer
	var _draft_avatar := "paw"
	var _avatar_display: Control

	func _init() -> void:
		page_id = "profile"
		title = UITheme.copy("我的")

	func build() -> void:
		content.add_child(UIKit.label(HomeData.text().brand_profile_title, UITheme.size("page_title", 34), true))
		content.add_child(UIKit.label(HomeData.text().brand_profile_body, UITheme.size("body", 16), false, true))
		_draft_avatar = String(ProfileService.data.get("avatar_id", "paw"))
		var card := UIKit.card(UITheme.color("paper_light"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		_avatar_display = _avatar_badge(_draft_avatar, 84)
		row.add_child(_avatar_display)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 6)
		var nick := UIKit.label(String(ProfileService.data.get("nickname", UITheme.copy("旅人"))), UITheme.size("world_title", 28), true)
		nick.name = "Nickname"
		info.add_child(nick)
		info.add_child(UIKit.label(UITheme.copy("万物的观察者"), UITheme.size("caption", 13), false, true))
		var edit_row := HBoxContainer.new()
		edit_row.add_theme_constant_override("separation", 10)
		_name_edit = LineEdit.new()
		_name_edit.max_length = 8
		_name_edit.placeholder_text = "最多 8 个字"
		_name_edit.text = String(ProfileService.data.get("nickname", UITheme.copy("旅人")))
		_name_edit.custom_minimum_size = Vector2(220, UITheme.space("touch", 48))
		_name_edit.add_theme_font_size_override("font_size", UITheme.size("body", 16))
		edit_row.add_child(_name_edit)
		edit_row.add_child(UIKit.button("保存", UIKit.Variant.SECONDARY, _save_identity))
		info.add_child(edit_row)
		row.add_child(info)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 20)
		margin.add_child(row)
		card.add_child(margin)
		content.add_child(card)

		content.add_child(UIKit.label("头像", UITheme.size("section", 20), true))
		_avatar_row = HBoxContainer.new()
		_avatar_row.add_theme_constant_override("separation", 10)
		for avatar in AVATARS:
			_avatar_row.add_child(_avatar_choice(avatar))
		content.add_child(_avatar_row)

		var stats: Dictionary = (ProfileService.data.get("stats", {}) as Dictionary)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		for pair in [
			[UITheme.copy("开始的旅程"), int(stats.get("journeys_started", 0))],
			[UITheme.copy("完成的旅程"), int(stats.get("journeys_completed", 0))],
			["收集的知识", (ProfileService.data.get("collected_facts", []) as Array).size()],
			["累计时长", "%d min" % int(float(stats.get("total_play_seconds", 0)) / 60.0)],
		]:
			var cell := UIKit.card(UITheme.color("paper"))
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var box := VBoxContainer.new()
			box.add_child(UIKit.label(str(pair[1]), UITheme.size("section", 20) + 4, true))
			box.add_child(UIKit.label(String(pair[0]), UITheme.size("caption", 13), false, true))
			var cell_margin := MarginContainer.new()
			for side in ["left", "right", "top", "bottom"]:
				cell_margin.add_theme_constant_override("margin_" + side, 14)
			cell_margin.add_child(box)
			cell.add_child(cell_margin)
			grid.add_child(cell)
		content.add_child(grid)

		content.add_child(UIKit.button("设置", UIKit.Variant.SECONDARY, func() -> void: open_settings.emit()))
		content.add_child(UIKit.button("关于洄", UIKit.Variant.SECONDARY, func() -> void: open_about.emit()))

	func _avatar_badge(avatar: String, size: int) -> Control:
		var holder := Panel.new()
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.custom_minimum_size = Vector2(size, size)
		holder.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.color("selected"), "pill"))
		var art: Texture2D = UIAssets.avatar(avatar)
		if art != null:
			var tex := TextureRect.new()
			tex.texture = art
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.set_anchors_preset(Control.PRESET_FULL_RECT)
			holder.add_child(tex)
			return holder
		var mark := PaperGlyph.new()
		mark.icon_id = avatar
		mark.ink = UITheme.color("moss")
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(mark)
		return holder

	func _avatar_choice(avatar: String) -> Control:
		var art: Texture2D = UIAssets.avatar(avatar)
		var label := ""
		var button := UIKit.button(label, UIKit.Variant.SECONDARY, func() -> void: _select_avatar(avatar))
		if art != null:
			button.icon = art
			button.expand_icon = true
		button.custom_minimum_size = Vector2(56, 56)
		if art == null:
			var mark := PaperGlyph.new()
			mark.icon_id = avatar
			mark.ink = UITheme.color("moss")
			mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			button.add_child(mark)
		button.set_meta("avatar", avatar)
		button.modulate = Color(1, 1, 1, 1.0 if avatar == _draft_avatar else 0.55)
		return button

	func _select_avatar(avatar: String) -> void:
		_draft_avatar = avatar
		if is_instance_valid(_avatar_row):
			for child in _avatar_row.get_children():
				var button: Button = child
				if button.has_meta("avatar"):
					button.modulate = Color(1, 1, 1, 1.0 if String(button.get_meta("avatar")) == avatar else 0.55)

	func _save_identity() -> void:
		var desired := ""
		if is_instance_valid(_name_edit):
			desired = _name_edit.text.strip_edges()
		if not ProfileService.set_identity(desired, _draft_avatar):
			if is_instance_valid(_name_edit):
				_name_edit.text = String(ProfileService.data.get("nickname", UITheme.copy("旅人")))
			return
		var nick := content.find_child("Nickname", true, false)
		if is_instance_valid(nick) and nick is Label:
			(nick as Label).text = String(ProfileService.data.get("nickname", UITheme.copy("旅人")))
		if is_instance_valid(_avatar_display):
			var row := _avatar_display.get_parent()
			row.remove_child(_avatar_display)
			_avatar_display.queue_free()
			_avatar_display = _avatar_badge(_draft_avatar, 84)
			row.add_child(_avatar_display)
			row.move_child(_avatar_display, 0)

# Light/reflection translated from the user's reference into the page itself.
# No rectangular image card; all ornament is resolution-independent drawing.
class PortalArt extends Control:
	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var c := Vector2(size.x * 0.52, size.y * 0.35)
		var r := minf(size.x * 0.23, 122.0)
		var horizon := size.y * 0.57
		var gold := Color("d9bb7c")
		for i in range(40, 0, -1):
			draw_circle(c, r + i * 3.5, Color(gold, 0.007))
		for i in range(8, 0, -1):
			draw_arc(c, r, 0, TAU, 128, Color("fff8df", 0.025), float(i * 3), true)
		draw_arc(c, r, 0, TAU, 128, Color("fffdf0", 0.96), 2.4, true)
		draw_line(Vector2(22, horizon), Vector2(size.x - 18, horizon), Color("a7ac91", 0.22), 1, true)
		# Broken mirrored circle. Increasing ripple distortion softens its lower edge.
		for i in 52:
			var t := float(i) / 51.0
			var y := horizon + 16 + t * r * 1.65
			var ellipse_x := sqrt(maxf(0.0, 1.0 - pow(t * 2.0 - 1.0, 2))) * r
			var shift := sin(t * 81.0) * (2.0 + t * 9.0)
			var alpha := 0.7 * (1.0 - t * 0.7)
			for side in [-1, 1]:
				var x: float = c.x + ellipse_x * float(side) + shift
				draw_line(Vector2(x - 6 - t * 6, y), Vector2(x + 6 + t * 6, y), Color("fffdf0", alpha), 2.0, true)
			if i % 4 == 0:
				draw_line(Vector2(c.x - r * 1.35, y), Vector2(c.x + r * 1.35, y), Color("86968b", 0.045), 1, true)
		# Restrained botanical marginalia; deliberately away from controls and copy.
		var stem := Vector2(size.x - 26, size.y - 38)
		for i in 5:
			var a := stem + Vector2(-i * 13, -i * 22)
			var b := a + Vector2(-13, -22)
			draw_line(a, b, Color("81916d", 0.42), 1.3, true)
			var side := -1.0 if i % 2 == 0 else 1.0
			var leaf := PackedVector2Array()
			for j in 25:
				var t := float(j) / 24.0
				leaf.append(a.lerp(b + Vector2(side * 24, -8), t) + Vector2(8 * sin(t * PI), -5 * sin(t * PI)))
			for j in range(24, -1, -1):
				var t := float(j) / 24.0
				leaf.append(a.lerp(b + Vector2(side * 24, -8), t) - Vector2(8 * sin(t * PI), -5 * sin(t * PI)))
			draw_colored_polygon(leaf, Color("99a27b", 0.18))
			draw_polyline(leaf, Color("81916d", 0.3), 1, true)
		draw_line(Vector2(28, 42), Vector2(92, 42), Color("879477", 0.5), 1, true)
		draw_circle(Vector2(103, 42), 2, Color("c69c5c", 0.7))
