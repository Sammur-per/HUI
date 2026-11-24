extends SceneTree

## ui_capture — acceptance screenshots for U5 (desktop, 1280x720).
## Seeds a realistic profile (cards, a journal, a live save) so the shots show
## real content instead of empty states everywhere.

const OUT := "res://docs/screenshots/ui-5/"
const ProfileScript = preload("res://scripts/core/profile_service.gd")

var state: Node
var saves: Node
var profile: Node
var router: Node
var shell: Control
var folder := "user://ui-capture/"

func _initialize() -> void:
	call_deferred("_run")

## 帧数在这个环境里跑得比真实时间快得多，截图必须按墙钟等待，否则会拍到动画中间态。
func _frames(count: int) -> void:
	await create_timer(float(count) * 0.02).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	print("UI_SHOT ", name, " err=", img.save_png(OUT + name + ".png"))

func _seed() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	profile = root.get_node("ProfileService")
	router = root.get_node("UIRouter")
	profile.configure(state, folder + "profile.json")
	saves.configure(state, folder + "save.json")
	ProfileScript.erase_family(profile.profile_path)
	ProfileScript.erase_family(saves.save_path)
	profile.load_profile()
	profile.set_identity("林间旅人", "leaf")
	profile.merge_legacy_facts(["fox_scent", "squirrel_cache", "hare_eyes"])
	profile.journey_started()
	profile.add_play_seconds(734)
	var journals: Array = [{
		"id": "cap-1", "world_id": "autumn_forest", "date": "2026-11-22T09:12:00Z",
		"title": "第一场雨", "body": "雨落在叶子上，像有人在很远的地方翻书。我躲在树根下面，等一只蜗牛慢慢爬过去。",
		"closing_line": "原来慢一点，也能到家。", "discovered_fact_ids": ["fox_scent"],
	}]
	profile.data["journals"] = journals
	profile.save_profile()
	saves.clear_save()
	saves.new_game()
	state.change_act(3)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_seed()
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	await _frames(10)
	shell = current_scene
	shell._transition.set("visible", false)

	for page in ["world", "create", "codex", "journal", "profile"]:
		router.go(page)
		await _frames(10)
		await _shot("u5-page-" + page)

	router.go("world")
	await _frames(6)
	shell._open_world_detail("fox")
	await _frames(10)
	await _shot("u5-sheet-world-detail")
	shell._sheet.close()
	await _frames(10)

	shell._open_fact("fox_scent")
	await _frames(10)
	await _shot("u5-sheet-card-front")
	shell._switch_card_tab(1)
	await _frames(8)
	await _shot("u5-sheet-card-source")
	shell._sheet.close()
	await _frames(10)

	shell._open_fact("fox_hearing")
	await _frames(10)
	await _shot("u5-sheet-card-undiscovered")
	shell._sheet.close()
	await _frames(10)

	shell._open_journal_reader(0)
	await _frames(10)
	await _shot("u5-sheet-journal-reader")
	shell._sheet.close()
	await _frames(10)

	router.open_overlay("settings")
	await _frames(10)
	await _shot("u5-sheet-settings")
	router.close_overlay()
	await _frames(10)

	router.open_overlay("about")
	await _frames(10)
	await _shot("u5-sheet-about")
	router.close_overlay()
	await _frames(10)

	shell._open_coming_soon("ai_create")
	await _frames(10)
	await _shot("u5-sheet-coming-soon")
	shell._sheet.close()
	await _frames(10)

	shell._open_pause()
	await _frames(10)
	await _shot("u5-sheet-pause")
	shell._sheet.close()
	await _frames(10)

	shell.show_return("fox")
	await _frames(210)
	await _shot("u5-return-ritual")
	shell._ritual.dismiss()
	await _frames(8)

	await _components()
	print("UI_CAPTURE_DONE")
	quit(0)

## 组件总览：按钮三态、Chip、进度条、空状态、ComingSoon 同一屏。
func _components() -> void:
	var board := Control.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := ColorRect.new()
	paper.color = UITheme.color("paper")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.add_child(paper)
	var column := VBoxContainer.new()
	column.position = Vector2(48, 36)
	column.size = Vector2(1184, 640)
	column.add_theme_constant_override("separation", 16)
	column.add_child(UIKit.label("组件总览 · Components", UITheme.size("page_title", 34) - 6, true))

	var button_row := HBoxContainer.new()
	button_row.add_theme_constant_override("separation", 12)
	button_row.add_child(UIKit.button("主按钮", UIKit.Variant.PRIMARY))
	button_row.add_child(UIKit.button("次按钮", UIKit.Variant.SECONDARY))
	button_row.add_child(UIKit.button("文字按钮", UIKit.Variant.TEXT))
	var disabled := UIKit.button("禁用", UIKit.Variant.SECONDARY)
	disabled.disabled = true
	button_row.add_child(disabled)
	column.add_child(button_row)

	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 10)
	chip_row.add_child(UIKit.chip("动物"))
	chip_row.add_child(UIKit.chip("物质", Color(UITheme.color("mineral"), 0.24)))
	chip_row.add_child(UIKit.chip("准备中", Color(UITheme.color("vermilion"), 0.18)))
	chip_row.add_child(UIKit.chip("待核对", Color(UITheme.color("vermilion"), 0.18)))
	column.add_child(chip_row)

	var progress_holder := UIKit.progress(0.62, 420, 8)
	column.add_child(progress_holder)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 14)
	var card := UIKit.card(UITheme.color("paper_light"))
	card.custom_minimum_size = Vector2(320, 120)
	var card_inner := VBoxContainer.new()
	card_inner.add_child(UIKit.label("卡片 · PaperCard", UITheme.size("section", 20), true))
	card_inner.add_child(UIKit.wrap_label("纸底 + 1px 描边 + 12/16 圆角，不使用阴影与渐变。", UITheme.size("caption", 13)))
	var card_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		card_margin.add_theme_constant_override("margin_" + side, 16)
	card_margin.add_child(card_inner)
	card.add_child(card_margin)
	card_row.add_child(card)
	var empty := UIKit.empty_state("空状态", "还没有内容时，给一句话而不是空白。")
	empty.custom_minimum_size = Vector2(320, 120)
	card_row.add_child(empty)
	column.add_child(card_row)

	var soon := UIKit.coming_soon("即将开放", "写一句愿望，让它真的长成一个世界。")
	soon.custom_minimum_size = Vector2(0, 150)
	column.add_child(soon)

	board.add_child(column)
	root.add_child(board)
	await _frames(8)
	await _shot("u5-components")
	root.remove_child(board)
	board.queue_free()
	await _frames(2)
