extends RefCounted

## The five navigation pages. Each has its own visual centre (spec §2), all built
## once from tokens and data — never re-instantiated on switch.

# ------------------------------------------------------------------ 世界
class WorldPage extends UIPage:
	signal open_world(world_id: String)
	signal continue_journey

	var hero: PanelContainer
	var _carousel: HBoxContainer
	var _hero_button: Button
	var _hero_stat: Label

	func _init() -> void:
		page_id = "world"
		title = "世界"

	func build() -> void:
		var head := VBoxContainer.new()
		head.add_theme_constant_override("separation", 4)
		var t := UIKit.label("万物之旅", UITheme.size("page_title", 34), true)
		head.add_child(t)
		head.add_child(UIKit.label("历万物之生，见天地之广。", UITheme.size("body", 16), false, true))
		content.add_child(head)

		hero = _build_hero()
		content.add_child(hero)

		var row_head := UIKit.label("探索其他世界", UITheme.size("section", 20), true)
		content.add_child(row_head)
		var shelf := PanelContainer.new()
		shelf.add_theme_stylebox_override("panel", UITheme.flat_box(Color(0, 0, 0, 0), "lg", false))
		var scroll := ScrollContainer.new()
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, 196)
		scroll.follow_focus = true
		_carousel = HBoxContainer.new()
		_carousel.add_theme_constant_override("separation", 14)
		scroll.add_child(_carousel)
		shelf.add_child(scroll)
		content.add_child(shelf)
		refresh()

	func _build_hero() -> PanelContainer:
		var card := UIKit.card(UITheme.color("paper_light"))
		card.custom_minimum_size = Vector2(0, 232)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		var cover := Panel.new()
		cover.custom_minimum_size = Vector2(320, 180)
		cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cover.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.world_color("fox"), "md"))
		var glyph := UIKit.label("幼", 60, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
		cover.add_child(glyph)
		row.add_child(cover)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 8)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UIKit.label("幼狐 · 森林篇", UITheme.size("world_title", 28), true))
		info.add_child(UIKit.label("天黑之前，带一点吃的回去。", UITheme.size("body", 16), false, true))
		_hero_stat = UIKit.label("", UITheme.size("caption", 13), false, true)
		_hero_stat.name = "Stat"
		info.add_child(_hero_stat)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 10)
		var go := UIKit.button("继续旅程", UIKit.Variant.PRIMARY, func() -> void: continue_journey.emit())
		_hero_button = go
		go.custom_minimum_size = Vector2(190, UITheme.space("touch", 48))
		actions.add_child(go)
		actions.add_child(UIKit.chip("进行中"))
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
			child.queue_free()
		var worlds: Array = HomeData.worlds()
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
		if is_instance_valid(hero):
			hero.visible = live
		if is_instance_valid(_hero_button):
			_hero_button.text = "继续旅程"
		if is_instance_valid(_hero_stat):
			_hero_stat.text = "前一局进行到第 %d 幕" % WorldState.get_act() if live else "尚未开始，可从任意世界出发。"

	func _world_card(entry: Dictionary) -> Control:
		var world_id := String(entry.get("id", ""))
		var card := UIKit.card(UITheme.color("paper"))
		card.custom_minimum_size = Vector2(272, 186)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		var cover := Panel.new()
		cover.custom_minimum_size = Vector2(0, 104)
		cover.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.world_color(world_id), "md"))
		var glyph := UIKit.label(String(entry.get("name", "?")).substr(0, 1), 40, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
		cover.add_child(glyph)
		box.add_child(cover)
		box.add_child(UIKit.label(String(entry.get("name", "")), UITheme.size("body", 16) + 2, true))
		var status := String(entry.get("status", "soon"))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(UIKit.chip(String(entry.get("tag", "动物")), Color(UITheme.color("moss"), 0.18)))
		var status_text := "可体验" if status == "playable" else ("准备中" if status == "preparing" else "敬请期待")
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

	func _init() -> void:
		page_id = "create"
		title = "创作"

	func build() -> void:
		var head := VBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		head.add_child(UIKit.label("万物皆可成为", UITheme.size("page_title", 34), true))
		head.add_child(UIKit.label("如果生命不止一种形态……", UITheme.size("body", 16), false, true))
		content.add_child(head)

		var wish := UIKit.card(UITheme.color("paper_light"))
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		var prompt := HBoxContainer.new()
		prompt.add_theme_constant_override("separation", 10)
		prompt.add_child(UIKit.label("想成为什么？说一句愿望", UITheme.size("body", 16) + 2, false))
		prompt.add_child(UIKit.chip("即将开放", Color(UITheme.color("vermilion"), 0.16)))
		inner.add_child(prompt)
		var examples := HBoxContainer.new()
		examples.add_theme_constant_override("separation", 10)
		for sample in ["一块肥皂", "一棵树", "一支马克笔"]:
			examples.add_child(UIKit.button(sample, UIKit.Variant.SECONDARY,
				func() -> void: soon_requested.emit()))
		inner.add_child(examples)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 22)
		margin.add_child(inner)
		wish.add_child(margin)
		content.add_child(wish)

		content.add_child(UIKit.label("我的创作", UITheme.size("section", 20), true))
		var empty := UIKit.empty_state("还没有作品", "开放后，你的愿望会出现在这里。")
		empty.custom_minimum_size = Vector2(0, 180)
		content.add_child(empty)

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
			if ProfileService.collected(String(fact.get("id", ""))):
				found += 1
		var head := HBoxContainer.new()
		var left := UIKit.label("万物图鉴", UITheme.size("page_title", 34), true)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(left)
		head.add_child(UIKit.label("%d / %d" % [found, facts.size()], UITheme.size("section", 20), false, true))
		content.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		for fact in facts:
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
		box.add_child(UIKit.label(String(fact.get("hint", "")) if not known else String(fact.get("title", "")), UITheme.size("caption", 13), false, true))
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
		head.add_child(UIKit.label("每一段生命，都值得被记住。", UITheme.size("body", 16), false, true))
		content.add_child(head)
		var journals: Array = ProfileService.data.get("journals", [])
		if journals.is_empty():
			var empty := UIKit.empty_state("故事尚未落笔", "走完一段生命，它会出现在这里。")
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
			content.add_child(card)

# ------------------------------------------------------------------ 我的
class ProfilePage extends UIPage:
	signal open_settings
	signal open_about

	func _init() -> void:
		page_id = "profile"
		title = "我的"

	func build() -> void:
		var card := UIKit.card(UITheme.color("paper_light"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var avatar := Panel.new()
		avatar.custom_minimum_size = Vector2(84, 84)
		avatar.add_theme_stylebox_override("panel", UITheme.flat_box(UITheme.color("selected"), "pill"))
		var mark := UIKit.label("爪", 34, true)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		avatar.add_child(mark)
		row.add_child(avatar)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 4)
		info.add_child(UIKit.label(String(ProfileService.data.get("nickname", "旅人")), UITheme.size("world_title", 28), true))
		info.add_child(UIKit.label("万物的观察者", UITheme.size("caption", 13), false, true))
		row.add_child(info)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 20)
		margin.add_child(row)
		card.add_child(margin)
		content.add_child(card)

		var stats := (ProfileService.data.get("stats", {}) as Dictionary)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		for pair in [
			["开始的旅程", int(stats.get("journeys_started", 0))],
			["完成的旅程", int(stats.get("journeys_completed", 0))],
			["收集的知识", ProfileService.data.get("collected_facts", []).size()],
			["累计时长", "%d min" % int(float(stats.get("total_play_seconds", 0)) / 60.0)],
		]:
			var cell := UIKit.card(UITheme.color("paper"))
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
