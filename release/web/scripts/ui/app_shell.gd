extends Control

var page := "home"
var history: Array[String] = []
var buttons: Dictionary = {}
var tuning: Dictionary
var words: Dictionary
var catalog: Array
var facts: Array
var game: Node2D
var paused := false
var card_index := 0
var card_back := false
var _profile: Node
var _saves: Node
var _state: Node
var _backdrop: HomeBackdrop
var _chrome: Control
var _modal: Control
var _modal_kind := ""
var _pause_button: Button
var _transition: PageTransition
var _toast: Label
var _toast_left := 0.0
var _profile_flush := 0.0
var _focused := true
var _card_panel: Panel
var _flipping := false
var _nickname: LineEdit
var _draft_avatar := "paw"
var _draft_name := ""
var _swipe_finger := -1
var _swipe_start := Vector2.ZERO
var _swipe_dragged := false
var _last_tick := 0
var _perf_seconds := 0.0
var _perf_frames: Array[float] = []
var _perf_page := ""
var entrance_chart:Control
var navigation:Control
var resume_section:=""

func _ready() -> void:
	get_viewport().gui_embed_subwindows=true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	tuning = WorldData.read_json("res://data/tuning.json")
	words = HomeData.text()
	catalog = HomeData.worlds()
	facts = FactsData.load_all().facts
	if not HomeData.validate_worlds({"worlds": catalog}) or not HomeData.validate_text(words) or not HomeData.validate_tuning(tuning):
		push_error("HUI_HOME invalid data")
		get_tree().quit(1)
		return
	Engine.max_fps = int(tuning.performance.target_fps)
	_profile = get_node("/root/ProfileService")
	_saves = get_node("/root/SaveService")
	_state = get_node("/root/WorldState")
	_backdrop = HomeBackdrop.new()
	_backdrop.configure(tuning.home)
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_chrome = Control.new()
	_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Overlay.add_child(_chrome)
	_pause_button = _button(_chrome, words.pause, Rect2(0, 0, tuning.pause_ui.button_size, tuning.pause_ui.button_size), pause_game, "pause")
	_pause_button.add_theme_font_size_override("font_size", int(tuning.home.small_font_size))
	for mode in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := _pause_button.get_theme_stylebox(mode).duplicate() as StyleBoxFlat
		box.set_content_margin_all(4)
		_pause_button.add_theme_stylebox_override(mode, box)
	_toast = ChapterStyle.label(int(tuning.home.small_font_size))
	_toast.add_theme_stylebox_override("normal", ChapterStyle.paper())
	_chrome.add_child(_toast)
	_toast.hide()
	_transition = PageTransition.new()
	_transition.duration = tuning.page_transition.duration_seconds
	_chrome.add_child(_transition)
	get_viewport().size_changed.connect(_resize)
	_last_tick = Time.get_ticks_usec()
	_resize()
	if _profile.read_only:
		toast(words.profile_readonly)
	print("HUI_HOME_READY page=home profile_facts=", _profile.data.collected_facts.size(), " viewport=", get_viewport_rect().size)

func _safe_rect() -> Rect2:
	var viewport := get_viewport_rect().size
	if not OS.has_feature("android"):
		return Rect2(Vector2.ZERO, viewport)
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, viewport)
	var ratio := viewport / screen
	return Rect2(Vector2(safe.position) * ratio, Vector2(safe.size) * ratio).intersection(Rect2(Vector2.ZERO, viewport))

func _resize() -> void:
	if not is_instance_valid(_backdrop):
		return
	_backdrop.size = get_viewport_rect().size
	_chrome.size = get_viewport_rect().size
	_transition.size = get_viewport_rect().size
	var safe := _safe_rect()
	_pause_button.position = safe.position + Vector2(tuning.pause_ui.side_margin, tuning.pause_ui.top_margin)
	_toast.position = Vector2((size.x - 640) / 2, size.y - 90)
	_toast.size = Vector2(640, 48)
	if not is_instance_valid(game):
		if page=="home" and is_instance_valid(entrance_chart) and entrance_chart.is_inside_tree():return
		_build_page()
	elif paused:
		_show_pause()

func _label(parent: Node, text: String, rect: Rect2, font_size := 0, left := false, ink := Color("#314C4A")) -> Label:
	var label := ChapterStyle.label(font_size if font_size > 0 else int(tuning.home.body_font_size), ink)
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if left:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(label)
	return label

func _skin(button: Button, accent := false) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", int(tuning.home.body_font_size))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := ChapterStyle.paper()
		box.bg_color = Color("#DECDA9") if state == "pressed" else Color("#F1E6CE")
		box.border_color = Color("#B77D55") if accent else Color("#A4AD91")
		box.set_border_width_all(2 if accent else 1)
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		box.content_margin_left = 16
		box.content_margin_right = 16
		button.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color("#314C4A") if state != "font_disabled_color" else Color("#929983"))

func _button(parent: Node, text: String, rect: Rect2, callback: Callable, id := "", accent := false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = Vector2(minf(rect.size.x, 48), 48)
	_skin(button, accent)
	parent.add_child(button)
	button.pressed.connect(callback)
	if not id.is_empty():
		buttons[id] = button
	return button

func _glyph(parent: Node, id: String, rect: Rect2, faint := false) -> PaperGlyph:
	var glyph := PaperGlyph.new()
	glyph.icon_id = id
	glyph.position = rect.position
	glyph.size = rect.size
	glyph.faint = faint
	parent.add_child(glyph)
	return glyph

func _panel(parent: Node, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", ChapterStyle.paper())
	parent.add_child(panel)
	return panel

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _build_page() -> void:
	if not is_instance_valid($PageHost):
		return
	_clear($PageHost)
	buttons.clear()
	buttons.pause = _pause_button
	_flipping = false
	_card_panel = null
	_backdrop.visible = page != "home"
	$PageHost.show()
	_pause_button.hide()
	match page:
		"home": _home()
		"legacy": _legacy_home()
		"profile": _personal()
		"cards": _cards()
		"card": _card_detail()
		"settings": _settings()
		"journals": _journals()
		"journal": _journal_reader()

func _header(title: String) -> Rect2:
	var area := _safe_rect().grow(-tuning.home.margin)
	_button($PageHost, words.back, Rect2(area.position, Vector2(112, tuning.home.button_height)), go_back, "back")
	_label($PageHost, title, Rect2(area.position + Vector2(140, 0), Vector2(area.size.x - 280, tuning.home.button_height)), 32)
	return Rect2(area.position + Vector2(0, tuning.home.header_height + 20), area.size - Vector2(0, tuning.home.header_height + 20))

func _home() -> void:
	var chart:=preload("res://scripts/ui/current_world_entrance.gd").new()
	$PageHost.add_child(chart)
	entrance_chart=chart
	var choices:=preload("res://scripts/ui/master_navigation.gd").new()
	navigation=choices
	$PageHost.add_child(choices)
	var entries:Dictionary=choices.entries
	choices.mount(self)
	var archive:=preload("res://scripts/core/fox_world/seven/world_store.gd").new()
	archive.directory=preload("res://scripts/core/return_life/volumes.gd").current_slot()
	var fox_caption:="森林存档保护" if archive.directory.is_empty() else ("进入狐狸森林" if archive.generations().is_empty() else "继续森林探索")
	for item:Array in [["create","创生 · 开启另一段生命",_product_route.bind("res://scenes/genesis/world.tscn")],["collection","生命收藏",_product_route.bind("res://scenes/return_life/gallery.tscn")],["atlas","翻阅已发现的物件",navigate.bind("cards")],["legacy","往日五幕",navigate.bind("legacy")],["settings","设置",navigate.bind("settings")]]:
		var button:=Button.new()
		_skin(button,item[0]=="forest_world")
		button.text=item[1]
		button.pressed.connect(item[2])
		var section: String = {"create":"创生","atlas":"图鉴","collection":"手记","settings":"归处"}.get(item[0],"万物")
		entries[section].add_child(button)
		buttons[item[0]]=button
	choices.hide()
	if get_tree().get_meta("return_to_navigation",false) or not resume_section.is_empty():
		if get_tree().has_meta("return_to_navigation"):get_tree().remove_meta("return_to_navigation")
		if is_instance_valid(chart.prologue):chart.prologue.finish(true)
		chart.hide()
		chart.process_mode=Node.PROCESS_MODE_DISABLED
		choices.show()
		navigation.select_tab("万物" if resume_section.is_empty() else resume_section)
		resume_section=""
		MusicService.play_theme("navigation")
	chart.selected.connect(func():
		var transition := create_tween()
		transition.tween_property(chart, "modulate:a", 0.0, 0.3)
		transition.tween_callback(func():
			chart.hide()
			chart.process_mode=Node.PROCESS_MODE_DISABLED)
		transition.tween_callback(func():
			choices.modulate.a = 0.0
			choices.show()
		)
		transition.tween_property(choices, "modulate:a", 1.0, 0.3)
	)

func _product_route(path:String)->void:
	if ResourceLoader.exists(path):
		MusicService.silence()
		get_tree().change_scene_to_file(path)
	else:
		toast("此入口尚未开放")

func _legacy_home() -> void:
	var area := _safe_rect().grow(-tuning.home.margin)
	var button_h: float = tuning.home.button_height
	var identity_width := 246.0
	var identity := _button($PageHost, "    " + _profile.data.nickname, Rect2(area.end.x - identity_width - 76, area.position.y, identity_width, button_h), navigate.bind("profile"), "profile")
	_glyph(identity, _profile.data.avatar_id, Rect2(10, 5, 46, 46))
	var settings_button := _button($PageHost, "", Rect2(area.end.x - 60, area.position.y, 60, button_h), navigate.bind("settings"), "settings")
	_glyph(settings_button, "settings", Rect2(8, 6, 44, 44))
	_label($PageHost, words.home_title, Rect2(area.position.x, area.position.y + 115, area.size.x * 0.37, 190), int(tuning.home.title_size))
	_label($PageHost, words.slogan, Rect2(area.position.x, area.position.y + 310, area.size.x * 0.38, 70), 24)
	var left := area.position.x + area.size.x * 0.43
	_label($PageHost, words.worlds, Rect2(left, area.position.y + 88, area.end.x - left, 48), 22, true)
	var scroll := ScrollContainer.new()
	scroll.name = "WorldCarousel"
	scroll.position = Vector2(left, area.position.y + 142)
	scroll.size = Vector2(area.end.x - left, tuning.home.world_card_height + 20)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	$PageHost.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(tuning.home.card_gap))
	scroll.add_child(row)
	var saved: Dictionary = _saves.peek_save()
	for world in catalog:
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(tuning.home.world_card_width, tuning.home.world_card_height)
		var style := ChapterStyle.paper()
		style.border_color = Color("#B77D55") if world.playable else Color("#A4AD91")
		style.set_border_width_all(2 if world.playable else 0)
		tile.add_theme_stylebox_override("panel", style)
		row.add_child(tile)
		var content := Control.new()
		content.mouse_filter = Control.MOUSE_FILTER_PASS
		content.custom_minimum_size = tile.custom_minimum_size - Vector2(48, 32)
		tile.add_child(content)
		var width: float = tuning.home.world_card_width - 48
		if world.playable:
			var fox := TextureRect.new()
			var atlas := AtlasTexture.new()
			atlas.atlas = load("res://assets/fox/fox_sheet.png")
			atlas.region = Rect2(0, 0, atlas.atlas.get_width() / 2.0, atlas.atlas.get_height() / 2.0)
			fox.texture = atlas
			fox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fox.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fox.position = Vector2((width - 124) / 2, 2)
			fox.size = Vector2(124, 124)
			fox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(fox)
		else:
			_glyph(content, world.icon_id, Rect2((width - 104) / 2, 12, 104, 104), true)
			tile.gui_input.connect(_world_tile_input.bind(content))
			var frame := DashedFrame.new()
			frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(frame)
		_label(content, world.name, Rect2(0, 128, width, 42), 30)
		_label(content, world.subtitle, Rect2(0, 174, width, 55), 18)
		if world.playable:
			var archive:=preload("res://scripts/core/fox_world/seven/world_store.gd").new()
			var caption:="进入狐狸森林" if archive.generations().is_empty() else "继续森林探索"
			_button(content, caption, Rect2(0,235,width,button_h), _open_seven_forest, "forest_world",true)
			var legacy_caption:String=words.continue_act % int(saved.state.act) if saved.ok else words.start
			_button(content,legacy_caption,Rect2(0,294,width,48),continue_journey if saved.ok else start_journey,"journey")

		else:
			var soon := _button(content, words.soon, Rect2(0, 242, width, button_h), _unavailable.bind(content), "world_" + world.id)
			soon.add_theme_font_size_override("font_size", int(tuning.home.small_font_size))
	_button($PageHost, words.knowledge_count % [_profile.data.collected_facts.size(), facts.size()], Rect2(area.position.x, area.end.y - 65, 300, button_h), navigate.bind("cards"), "knowledge")
	var wish := _button($PageHost, words.wish_placeholder, Rect2(area.end.x - 540, area.end.y - 65, 540, button_h), func() -> void: _unavailable(buttons.wish), "wish")
	var dashed := DashedFrame.new()
	dashed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dashed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wish.add_child(dashed)

class DashedFrame extends Control:
	func _draw() -> void:
		var points := [Vector2(2, 2), Vector2(size.x - 2, 2), size - Vector2(2, 2), Vector2(2, size.y - 2)]
		for index in 4:
			var start: Vector2 = points[index]
			var end: Vector2 = points[(index + 1) % 4]
			var length := start.distance_to(end)
			var direction := (end - start).normalized()
			for at in range(0, int(length), 15):
				draw_line(start + direction * at, start + direction * minf(at + 7, length), Color("#A4AD91"), 1, true)

func _unavailable(control: Control) -> void:
	toast(words.on_the_way)
	if is_instance_valid(control):
		var original := control.position
		var tween := create_tween()
		tween.tween_property(control, "position:x", original.x + 4, 0.06)
		tween.tween_property(control, "position:x", original.x - 4, 0.08)
		tween.tween_property(control, "position:x", original.x, 0.06)

func _world_tile_input(event: InputEvent, control: Control) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_unavailable(control)

func navigate(target: String) -> void:
	if _transition.active:
		return
	if page=="home" and is_instance_valid(navigation) and navigation.visible:
		resume_section=navigation.tabs.get_tab_title(navigation.tabs.current_tab)
	history.append(page)
	_transition.play(func() -> void: page = target; _build_page())

func go_back() -> void:
	if page=="home" and is_instance_valid(entrance_chart) and is_instance_valid(entrance_chart.prologue):
		entrance_chart.prologue.finish(true)
		return
	if _transition.active:
		return
	if is_instance_valid(_modal):
		if _modal_kind == "pause":
			resume_game()
			return
		_close_modal()
		if paused:
			_show_pause()
		return
	if is_instance_valid(game):
		if paused:
			resume_game()
		else:
			pause_game()
		return
	if history.is_empty():
		_confirm(words.exit_title, words.exit_body, _exit)
		return
	var target: String = history.pop_back()
	_transition.play(func() -> void: page = target; _build_page())

func start_journey() -> void:
	if _transition.active:
		return
	if not _saves.clear_save() or not _saves.new_game():
		toast(words.save_failed)
		return
	if not _profile.journey_started():
		toast(words.save_failed)
	_enter_forest()

func continue_journey() -> void:
	if _transition.active:
		return
	if not _saves.load_game():
		toast(words.save_failed)
		_build_page()
		return
	_profile.merge_legacy_facts(_state.get_discovered_facts())
	_enter_forest()

func _enter_forest() -> void:
	_close_modal()
	_clear_game_input()
	get_tree().paused = true
	_transition.play(func() -> void:
		_free_game()
		_clear($PageHost)
		$PageHost.hide()
		_backdrop.hide()
		game = load(catalog[0].entry_scene).instantiate()
		game.process_mode = Node.PROCESS_MODE_PAUSABLE
		$GameHost.add_child(game)
		paused = false
		page = "forest"
		history.clear()
		get_tree().paused = false
		_pause_button.show()
		print("HUI_NAV forest act=", _state.get_act(), " intro=", game.chapter.sequence.active)
	)

func _free_game() -> void:
	if is_instance_valid(game):
		$GameHost.remove_child(game)
		game.free()
	game = null

func request_restart() -> void:
	_confirm(words.restart_title, words.restart_body, start_journey)

func _clear_game_input() -> void:
	_swipe_finger = -1
	if not is_instance_valid(game):
		return
	game.player.joystick._reset()
	game.player.interrupt_input()
	game.chapter.sniff_button.clear_touch()
	game.chapter.interact_button.clear_touch()

func pause_game() -> void:
	if not is_instance_valid(game) or paused or _transition.active:
		return
	_clear_game_input()
	paused = true
	get_tree().paused = true
	_show_pause()

func _show_pause() -> void:
	_close_modal()
	var panel := _modal_panel(Vector2(tuning.pause_ui.menu_width, tuning.pause_ui.menu_height))
	_modal_kind = "pause"
	var width := panel.size.x
	_label(panel, words.pause_title, Rect2(24, 24, width - 48, 64), 32)
	_button(panel, words.resume, Rect2(40, 116, width - 80, 56), resume_game, "resume")
	_button(panel, words.home, Rect2(40, 194, width - 80, 56), return_home, "return_home")
	_button(panel, words.restart, Rect2(40, 272, width - 80, 56), request_restart, "pause_restart")

func resume_game() -> void:
	_close_modal()
	_clear_game_input()
	paused = false
	get_tree().paused = false

func return_home() -> void:
	if not is_instance_valid(game) or _transition.active:
		return
	if not _saves.save_game() or (not _profile.read_only and not _profile.save_profile()):
		toast(words.save_failed)
		return
	_close_modal()
	_transition.play(func() -> void:
		_free_game()
		paused = false
		get_tree().paused = false
		page = "home"
		history.clear()
		_build_page()
		print("HUI_NAV home saved act=", _state.get_act())
	)

func _modal_panel(dimensions: Vector2) -> Panel:
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_chrome.add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(0.16, 0.24, 0.21, 0.25)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(shade)
	_chrome.move_child(_toast, -1)
	_chrome.move_child(_transition, -1)
	return _panel(_modal, Rect2((get_viewport_rect().size - dimensions) / 2, dimensions))

func _close_modal() -> void:
	if is_instance_valid(_modal):
		_chrome.remove_child(_modal)
		_modal.queue_free()
	_modal = null
	_modal_kind = ""

func _confirm(title: String, body: String, confirmed: Callable) -> void:
	_close_modal()
	var panel := _modal_panel(Vector2(tuning.modal_ui.width, tuning.modal_ui.height))
	_modal_kind = "confirm"
	var padding: float = tuning.modal_ui.padding
	_label(panel, title, Rect2(padding, 18, panel.size.x - padding * 2, 60), 30)
	_label(panel, body, Rect2(padding, 88, panel.size.x - padding * 2, 132), 22)
	_button(panel, words.cancel, Rect2(padding, panel.size.y - 84, 210, 56), _cancel_confirm, "cancel")
	_button(panel, words.confirm, Rect2(panel.size.x - padding - 210, panel.size.y - 84, 210, 56), func() -> void: _close_modal(); confirmed.call(), "confirm", true)

func _cancel_confirm() -> void:
	_close_modal()
	if paused:
		_show_pause()

func _personal() -> void:
	var area := _header(words.profile)
	var width := minf(area.size.x, tuning.profile_ui.content_width)
	var x := area.position.x + (area.size.x - width) / 2
	var y := area.position.y
	_glyph($PageHost, _profile.data.avatar_id, Rect2(x, y + 8, 80, 80))
	_label($PageHost, words.nickname, Rect2(x + 104, y, 180, 32), 18, true)
	_nickname = LineEdit.new()
	_nickname.text = _profile.data.nickname
	_nickname.max_length = 8
	_nickname.placeholder_text = words.nickname_hint
	_nickname.position = Vector2(x + 104, y + 37)
	_nickname.size = Vector2(270, 56)
	_nickname.add_theme_font_size_override("font_size", 24)
	_nickname.add_theme_color_override("font_color", Color("#314C4A"))
	_nickname.add_theme_color_override("caret_color", Color("#B77D55"))
	for state in ["normal", "focus", "read_only"]:
		_nickname.add_theme_stylebox_override(state, ChapterStyle.paper())
	$PageHost.add_child(_nickname)
	_draft_avatar = _profile.data.avatar_id
	_button($PageHost, words.save, Rect2(x + 392, y + 37, 116, 56), _save_identity, "save_identity")
	_label($PageHost, words.avatar, Rect2(x + 540, y, width - 540, 32), 18, true)
	for index in HomeData.AVATARS.size():
		var id: String = HomeData.AVATARS[index]
		var dimensions: float = tuning.profile_ui.avatar_size
		var button := _button($PageHost, "", Rect2(x + 540 + index * (dimensions + 4), y + 37, dimensions, dimensions), _select_avatar.bind(id), "avatar_" + id, id == _draft_avatar)
		button.tooltip_text = words["avatar_" + id]
		_glyph(button, id, Rect2(8, 8, dimensions - 16, dimensions - 16))
	var values := [str(int(_profile.data.stats.journeys_started)), str(int(_profile.data.stats.journeys_completed)), "%d/%d" % [_profile.data.collected_facts.size(), facts.size()], words.time_format % [int(_profile.data.stats.total_play_seconds / 3600), int(_profile.data.stats.total_play_seconds / 60) % 60]]
	var titles := [words.journeys_started, words.journeys_completed, words.knowledge, words.play_time]
	var stat_width := (width - 3 * 18) / 4
	for index in 4:
		var panel := _panel($PageHost, Rect2(x + index * (stat_width + 18), y + 150, stat_width, tuning.profile_ui.stat_height))
		_label(panel, values[index], Rect2(8, 10, stat_width - 16, 48), 30)
		_label(panel, titles[index], Rect2(8, 62, stat_width - 16, 32), 18)
	_button($PageHost, words.knowledge, Rect2(x, y + 306, width / 2 - 12, 72), navigate.bind("cards"), "profile_cards")
	_button($PageHost, words.records, Rect2(x + width / 2 + 12, y + 306, width / 2 - 12, 72), navigate.bind("journals"), "journals")

func _select_avatar(id: String) -> void:
	_draft_avatar = id
	for key in HomeData.AVATARS:
		_skin(buttons["avatar_" + key], key == id)

func _save_identity() -> void:
	if not _profile.valid_nickname(_nickname.text.strip_edges()):
		toast(words.name_invalid)
		return
	if not _profile.set_identity(_nickname.text, _draft_avatar):
		toast(words.save_failed)
		return
	_build_page()
	toast(words.saved)

func _cards() -> void:
	var area := _header(words.knowledge)
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	$PageHost.add_child(scroll)
	var groups := VBoxContainer.new()
	groups.custom_minimum_size.x = area.size.x
	groups.add_theme_constant_override("separation", int(tuning.cards.gap))
	scroll.add_child(groups)
	for world in catalog:
		var indices: Array[int] = []
		var count := 0
		for index in facts.size():
			if facts[index].world_id == world.id:
				indices.append(index)
				count += int(_profile.collected(facts[index].id))
		if indices.is_empty():
			continue
		var header := ChapterStyle.label(23)
		header.text = world.name + "  ·  " + words.collected_count % [count, indices.size()]
		header.custom_minimum_size.y = 42
		groups.add_child(header)
		var grid := GridContainer.new()
		grid.columns = int(tuning.cards.grid_columns)
		grid.add_theme_constant_override("h_separation", int(tuning.cards.gap))
		grid.add_theme_constant_override("v_separation", int(tuning.cards.gap))
		groups.add_child(grid)
		var tile_width: float = (area.size.x - tuning.cards.gap * (grid.columns - 1)) / grid.columns
		for index in indices:
			var fact: Dictionary = facts[index]
			var found: bool = _profile.collected(fact.id)
			var tile := _button(grid, "", Rect2(0, 0, tile_width, tuning.cards.card_height), open_card.bind(index) if found else toast.bind(words.not_found), "fact_" + fact.id)
			tile.custom_minimum_size = Vector2(tile_width, tuning.cards.card_height)
			_glyph(tile, fact.icon_id if found else "leaf", Rect2(22, 24, tuning.cards.icon_size, tuning.cards.icon_size), not found)
			_label(tile, fact.title if found else words.not_found, Rect2(104, 22, tile_width - 130, 46), 27, true)
			_label(tile, fact.text if found else fact.hint, Rect2(24, 96, tile_width - 48, 80), 21, true, Color("#314C4A") if found else Color("#82907B"))
			if found and not fact.verified and OS.is_debug_build():
				_label(tile, words.unverified, Rect2(tile_width - 100, 5, 88, 24), 16, false, Color("#96734D"))

func open_card(index: int) -> void:
	if index < 0 or index >= facts.size() or not _profile.collected(facts[index].id):
		return
	card_index = index
	card_back = false
	navigate("card")

func _card_detail() -> void:
	var area := _header(words.knowledge)
	var dimensions := Vector2(tuning.cards.detail_width, tuning.cards.detail_height)
	_card_panel = _panel($PageHost, Rect2(Vector2((size.x - dimensions.x) / 2, area.position.y + 12), dimensions))
	_card_panel.pivot_offset = dimensions / 2
	_card_panel.gui_input.connect(_card_gui_input)
	_card_contents()
	_button($PageHost, words.previous, Rect2(_card_panel.position.x - 126, _card_panel.position.y + 170, 110, 56), _cycle_card.bind(-1), "previous")
	_button($PageHost, words.next, Rect2(_card_panel.position.x + dimensions.x + 16, _card_panel.position.y + 170, 110, 56), _cycle_card.bind(1), "next")
	_label($PageHost, words.card_help, Rect2(_card_panel.position.x, _card_panel.position.y + dimensions.y + 12, dimensions.x, 40), 18)

func _card_contents() -> void:
	_clear(_card_panel)
	var fact: Dictionary = facts[card_index]
	var width := _card_panel.size.x
	_glyph(_card_panel, fact.icon_id, Rect2((width - 64) / 2, 20, 64, 64))
	_label(_card_panel, fact.title, Rect2(32, 92, width - 64, 48), 32)
	if card_back:
		var date: Variant = _profile.first_discovered_at(fact.id)
		var date_text: String = words.imported_date if date == null else _local_date(date)
		var world_name := ""
		for world in catalog:
			if world.id == fact.world_id:
				world_name = world.name
		_label(_card_panel, words.source_line % fact.source_title + "\n" + words.world_act_line % [world_name, int(fact.act)] + "\n" + words.date_line % date_text, Rect2(40, 154, width - 80, 150), 22)
	else:
		_label(_card_panel, fact.text, Rect2(48, 156, width - 96, 130), 26)
	if not fact.verified and OS.is_debug_build():
		_label(_card_panel, words.unverified, Rect2(width - 110, 12, 96, 32), 17, false, Color("#96734D"))
	_button(_card_panel, words.front if card_back else words.flip, Rect2(60, _card_panel.size.y - 82, width - 120, 56), flip_card, "flip")

func flip_card() -> void:
	if _flipping or not is_instance_valid(_card_panel):
		return
	_flipping = true
	var tween := create_tween().bind_node(_card_panel)
	tween.tween_property(_card_panel, "scale:x", 0.02, tuning.cards.flip_seconds / 2)
	tween.tween_callback(func() -> void: card_back = not card_back; _card_contents())
	tween.tween_property(_card_panel, "scale:x", 1.0, tuning.cards.flip_seconds / 2)
	tween.tween_callback(func() -> void: _flipping = false)

func _card_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not _swipe_dragged:
		flip_card()

func _cycle_card(step: int) -> void:
	if _flipping or page != "card":
		return
	var indices: Array[int] = []
	for index in facts.size():
		if _profile.collected(facts[index].id):
			indices.append(index)
	if indices.is_empty():
		return
	card_index = indices[posmod(indices.find(card_index) + step, indices.size())]
	card_back = false
	_build_page()

func _local_date(utc: String) -> String:
	var seconds := Time.get_unix_time_from_datetime_string(utc) + int(Time.get_time_zone_from_system().bias) * 60
	return Time.get_datetime_string_from_unix_time(seconds, true)

func _settings() -> void:
	var area := _header(words.settings)
	var panel := _panel($PageHost, Rect2(Vector2((size.x - 660) / 2, area.position.y + 30), Vector2(660, 330)))
	_label(panel, words.volume, Rect2(32, 25, 250, 50), 26, true)
	_button(panel, "−", Rect2(290, 28, 64, 56), _volume_step.bind(-0.1), "volume_down")
	_label(panel, "%d%%" % roundi(_profile.data.settings.master_volume * 100), Rect2(364, 28, 160, 56), 26)
	_button(panel, "+", Rect2(542, 28, 64, 56), _volume_step.bind(0.1), "volume_up")
	var online:=get_tree().has_meta("online_memoir_enabled")
	_button(panel,"AI 生命手记 · "+("已启用" if online else "离线整理"),Rect2(40,115,580,56),_toggle_memoir,"memoir_mode")
	_button(panel, words.clear_all, Rect2(40, 198, 580, 64), request_clear_all, "clear_all")

func _toggle_memoir()->void:
	if get_tree().has_meta("online_memoir_enabled"):
		get_tree().remove_meta("online_memoir_enabled")
	else:
		get_tree().set_meta("online_memoir_enabled",true)
	_build_page()

func _volume_step(amount: float) -> void:
	if not _profile.set_volume(clampf(_profile.data.settings.master_volume + amount, 0, 1)):
		toast(words.save_failed)
	_build_page()

func request_clear_all() -> void:
	_confirm(words.clear_title, words.clear_body, func() -> void: _confirm(words.clear_second_title, words.clear_second_body, _clear_all_data))

func _clear_all_data() -> void:
	if not _saves.clear_save() or not _profile.clear_all(_saves.save_path):
		toast(words.save_failed)
		return
	_state.reset()
	page = "home"
	history.clear()
	_build_page()

func _journals() -> void:
	var area := _header(words.records)
	if _profile.data.journals.is_empty():
		_glyph($PageHost, "ripple", Rect2(size.x / 2 - 60, area.position.y + 60, 120, 120), true)
		_label($PageHost, words.records_empty, Rect2(area.position.x, area.position.y + 200, area.size.x, 100), 25)
		return
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	$PageHost.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	scroll.add_child(column)
	for index in _profile.data.journals.size():
		var journal: Dictionary = _profile.data.journals[index]
		var world_name: String = journal.world_id
		for world in catalog:
			if world.id == journal.world_id:
				world_name = world.name
		var tile := _button(column, "", Rect2(0, 0, area.size.x - 24, 150), _open_journal.bind(index), "journal_" + str(index))
		tile.custom_minimum_size = Vector2(area.size.x - 24, 150)
		_label(tile, words.records_date % [_local_date(journal.date), world_name], Rect2(24, 10, tile.size.x - 48, 30), 18, true)
		_label(tile, journal.title, Rect2(24, 48, tile.size.x - 48, 42), 28, true)
		_label(tile, journal.closing_line, Rect2(24, 96, tile.size.x - 48, 36), 21, true)

var _journal_index := 0

func _open_journal(index: int) -> void:
	_journal_index = index
	navigate("journal")

func _journal_reader() -> void:
	var journal: Dictionary = _profile.data.journals[_journal_index]
	var sequence := TextSequence.new()
	$PageHost.add_child(sequence)
	sequence.configure(tuning.text, {"continue": words.read_next, "skip": words.back})
	var lines: Array = [{"text": journal.title, "is_wish": false}]
	var offset := 0
	while offset < journal.body.length():
		lines.append({"text": journal.body.substr(offset, 100), "is_wish": false})
		offset += 100
	lines.append({"text": journal.closing_line, "is_wish": true})
	sequence.finished.connect(go_back)
	sequence.play(lines)
	sequence._text.position.y = size.y / 2 - 160
	sequence._text.size.y = 320

func toast(message: String) -> void:
	_toast.text = message
	_toast_left = 3
	_toast.show()

func _exit() -> void:
	if not _profile.read_only and not _profile.save_profile():
		toast(words.save_failed)
		return
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		go_back()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if page != "card" or _transition == null or _transition.active or is_instance_valid(_modal):
		return
	if event is InputEventScreenTouch:
		if event.pressed and _swipe_finger == -1:
			_swipe_finger = event.index
			_swipe_start = event.position
			_swipe_dragged = false
		elif not event.pressed and event.index == _swipe_finger:
			_swipe_finger = -1
			if not event.canceled and absf(event.position.x - _swipe_start.x) > 80:
				_swipe_dragged = true
				_cycle_card(-1 if event.position.x > _swipe_start.x else 1)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _swipe_finger:
		_swipe_dragged = absf(event.position.x - _swipe_start.x) > 80

func _process(delta: float) -> void:
	if not is_instance_valid(_profile):
		return
	_toast_left = maxf(0, _toast_left - delta)
	_toast.visible = _toast_left > 0
	if is_instance_valid(game) and not paused and _focused and not game.chapter.sequence.active and not _transition.active:
		_profile.add_play_seconds(delta)
	_profile_flush += delta
	if _profile_flush >= tuning.home.profile_flush_seconds:
		_profile_flush = 0
		if _profile.dirty:
			_profile.save_profile()
	var tick := Time.get_ticks_usec()
	var elapsed := (tick - _last_tick) / 1000000.0
	_last_tick = tick
	if not OS.is_debug_build() or not _focused or not page in ["home", "cards"] or _transition.active:
		_perf_frames.clear()
		_perf_seconds = 0
		return
	if _perf_page != page:
		_perf_page = page
		_perf_frames.clear()
		_perf_seconds = 0
	_perf_seconds += elapsed
	_perf_frames.append(elapsed * 1000)
	if _perf_seconds >= tuning.home.sample_interval_seconds:
		_perf_frames.sort()
		print("HUI_UI_PERF page=%s fps=%.2f seconds=%.3f frames=%d p95_ms=%.2f max_ms=%.2f leaves=%d" % [page, _perf_frames.size() / _perf_seconds, _perf_seconds, _perf_frames.size(), _perf_frames[mini(int(_perf_frames.size() * 0.95), _perf_frames.size() - 1)], _perf_frames[-1], _backdrop.leaves.size()])
		_perf_seconds = 0
		_perf_frames.clear()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and is_instance_valid(_transition):
		go_back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
		_clear_game_input()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true
		_last_tick = Time.get_ticks_usec()

func _open_seven_forest()->void:
	MusicService.play_theme("forest")
	if not _transition.active:
		var tree := get_tree()
		if tree.root.has_node("ForestEntryCurtain"):return
		var curtain := CanvasLayer.new()
		curtain.name = "ForestEntryCurtain"
		curtain.layer = 125
		tree.root.add_child(curtain)
		var black := ColorRect.new()
		black.color = Color.BLACK
		curtain.add_child(black)
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if DisplayServer.get_name()=="headless":await tree.process_frame
		else:await RenderingServer.frame_post_draw
		var error := tree.change_scene_to_file("res://scenes/fox_world/seven/forest.tscn")
		if error != OK:curtain.queue_free()
