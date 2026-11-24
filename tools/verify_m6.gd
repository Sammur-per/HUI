extends SceneTree

const ProfileScript = preload("res://scripts/core/profile_service.gd")
var state: Node
var saves: Node
var profile: Node
var app: Control
var assertions := 0
var failures: Array[String] = []
var folder := "user://m6-verification/"

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures.append(message)
		push_error("M6_TEST " + message)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _write(path: String, value: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "fixture writable")
	if file != null:
		file.store_string(JSON.stringify(value, "", true, true))
		file.close()

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	profile = root.get_node("ProfileService")
	profile.configure(state, folder + "profile.json")
	saves.configure(state, folder + "save.json")
	ProfileScript.erase_family(profile.profile_path)
	ProfileScript.erase_family(saves.save_path)
	profile.load_profile()
	_test_data()
	_test_profile()
	_test_legacy()
	change_scene_to_file("res://scenes/app_legacy.tscn")
	await scene_changed
	await _frames(3)
	app = current_scene
	# Keep the production transitions, but shorten only this test instance.
	app._transition.duration = 0.04
	await _test_journey_safety()
	await _test_navigation()
	await _test_cards_and_pages()
	await _test_clear_all()
	profile.save_profile()
	_expect(profile.read_file(profile.profile_path).ok, "final profile remains readable")
	print("M6_TEST ", "PASS" if failures.is_empty() else "FAIL", " assertions=", assertions, " profile/migration/restart/navigation/cards/backup/release")
	get_tree_safe_unpause()
	quit(0 if failures.is_empty() else 1)

func get_tree_safe_unpause() -> void:
	paused = false

func _test_data() -> void:
	_expect(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_LANDSCAPE, "Godot 4.7 canonical orientation key selects landscape")
	var worlds := WorldData.read_json("res://data/worlds.json")
	var words := HomeData.text()
	var tuning := WorldData.read_json("res://data/tuning.json")
	_expect(HomeData.validate_worlds(worlds) and HomeData.validate_text(words) and HomeData.validate_tuning(tuning), "home catalogs valid")
	var events: Array = WorldData.read_json("res://data/events.json").events
	var facts := FactsData.load_all()
	_expect(FactsData.validate(facts, events), "expanded knowledge schema valid")
	var titles := ["嗅觉", "藏起来的松果", "两侧的眼睛", "听见的声音"]
	var hints := ["清晨的林子里，用鼻子找找看", "林间有沙沙的挖土声", "溪边有只总在警惕的兔子", "在溪边，静下来等一等"]
	for index in 4:
		_expect(facts.facts[index].title == titles[index] and facts.facts[index].hint == hints[index], "approved title and hint exact")
		_expect(not facts.facts[index].verified and facts.facts[index].source == "待核对", "no invented provenance")
	for key in ["title", "world_id", "act", "hint", "icon_id", "source_title"]:
		var bad := facts.duplicate(true)
		bad.facts[0].erase(key)
		_expect(not FactsData.validate(bad, events), "missing card field rejected: " + key)
	for key in ["world_id", "icon_id"]:
		var bad := facts.duplicate(true)
		bad.facts[0][key] = "unknown"
		_expect(not FactsData.validate(bad, events), "unknown card reference rejected")
	for key in ["name", "playable", "entry_scene"]:
		var bad := worlds.duplicate(true)
		bad.worlds[0].erase(key)
		_expect(not HomeData.validate_worlds(bad), "world required field rejected")
	var bad := worlds.duplicate(true)
	bad.worlds[1].id = bad.worlds[0].id
	_expect(not HomeData.validate_worlds(bad), "duplicate world rejected")
	bad = tuning.duplicate(true)
	bad.home.leaf_count = 9
	_expect(not HomeData.validate_tuning(bad), "leaf pool capped at eight")
	bad = tuning.duplicate(true)
	bad.pause_ui.button_size = 47
	_expect(not HomeData.validate_tuning(bad), "pause target minimum 48")
	var text_bad := words.duplicate(true)
	text_bad.erase("restart_body")
	_expect(not HomeData.validate_text(text_bad), "missing UI text rejected")

func _test_profile() -> void:
	_expect(profile.validate(profile.snapshot()), "default profile valid")
	var identity: Dictionary = profile.snapshot()
	_expect(profile.set_identity("林间旅人", "leaf"), "identity saved")
	_expect(profile.set_volume(0.4), "volume saved")
	profile.add_play_seconds(61.5)
	profile.journey_started()
	var before: Dictionary = profile.snapshot()
	_expect(profile.load_profile() and profile.snapshot() == before, "profile round trip normalized and exact")
	for name in ["", "123456789", "坏\n名字", "前\t后", "\u2028"]:
		_expect(not profile.set_identity(name, "paw"), "invalid nickname rejected")
	_expect(not profile.set_identity("旅人", "upload") and not profile.set_volume(-1) and not profile.set_volume(INF), "avatar and volume bounds enforced")
	for field in ProfileScript.KEYS:
		var bad: Dictionary = before.duplicate(true)
		bad.erase(field)
		_expect(not profile.validate(bad), "missing profile field rejected: " + field)
	for date in ["2026-02-30T01:00:00Z", "2026-13-01T01:00:00Z", "2026-01-01T99:00:00Z", "tomorrow"]:
		_expect(not ProfileScript.valid_date(date), "invalid date rejected without parser errors")
	_expect(ProfileScript.valid_date("2024-02-29T01:00:00Z"), "leap date accepted")
	var path: String = profile.profile_path
	# A failed write retains the primary, then retries the same memory mutation.
	var old_bytes := FileAccess.get_file_as_string(path)
	DirAccess.make_dir_absolute(path + ".tmp")
	_expect(not profile.set_identity("待重试", "moon") and profile.dirty, "failed write remains pending")
	_expect(FileAccess.get_file_as_string(path) == old_bytes, "failed write keeps previous primary")
	DirAccess.remove_absolute(path + ".tmp")
	_expect(profile.save_profile() and profile.load_profile() and profile.data.nickname == "待重试", "pending write retries safely")
	var good: Dictionary = profile.snapshot()
	_write(path + ".bak", good)
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	_expect(profile.load_profile() and profile.snapshot() == good, "damaged primary recovers valid backup")
	_expect(profile.read_file(path).ok, "recovered primary readable")
	ProfileScript.erase_family(path)
	broken = FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("[]")
	broken.close()
	_expect(profile.load_profile() and profile.snapshot() == identity, "no backup damage falls back to defaults")
	var future := ProfileScript.defaults()
	future.version = 99
	_write(path, future)
	var future_bytes := FileAccess.get_file_as_string(path)
	_expect(not profile.load_profile() and profile.read_only and not profile.save_profile(), "future profile write blocked")
	_expect(FileAccess.get_file_as_string(path) == future_bytes, "future profile bytes preserved")
	ProfileScript.erase_family(path)
	profile.load_profile()
	# A valid journal is preserved when unrelated settings are written; no
	# production API creates journals in M6.
	var journal := {"id": "fixture", "world_id": "autumn_forest", "date": "2026-11-23T01:23:45Z", "title": "测试手记", "body": "只读的已有记录", "closing_line": "风停了一会儿", "discovered_fact_ids": ["fox_scent"]}
	var with_journal: Dictionary = profile.snapshot()
	with_journal.journals = [journal]
	_write(path, with_journal)
	profile.load_profile()
	profile.set_volume(0.8)
	profile.load_profile()
	_expect(profile.data.journals == [journal], "journal JSON preserved verbatim by profile writes")

func _test_legacy() -> void:
	state.reset()
	state.fact_discovered.disconnect(profile._discovered)
	state.log_event("smelled_berry", "测试旧旅程中的发现")
	state.fact_discovered.connect(profile._discovered)
	_expect(profile.merge_legacy_facts(state.get_discovered_facts()), "old journey discoveries imported")
	_expect(profile.collected("fox_scent") and profile.first_discovered_at("fox_scent") == null, "legacy date remains unknown")
	var count: int = profile.data.collected_facts.size()
	profile.merge_legacy_facts(state.get_discovered_facts())
	_expect(profile.data.collected_facts.size() == count, "legacy import idempotent")
	state.log_event("smelled_acorn", "测试新发生的发现")
	var stamp: Variant = profile.first_discovered_at("squirrel_cache")
	_expect(stamp is String and ProfileScript.valid_date(stamp), "new discovery gets real UTC date")
	state.log_event("smelled_acorn", "重复嗅闻")
	profile.merge_legacy_facts(["squirrel_cache"])
	_expect(profile.first_discovered_at("squirrel_cache") == stamp and profile.data.collected_facts.size() == count + 1, "repeat does not replace first date or duplicate")
	var snapshot: Dictionary = profile.snapshot()
	_expect(profile.load_profile() and profile.snapshot() == snapshot, "collected facts persist across load")
	var bad: Dictionary = snapshot.duplicate(true)
	bad.collected_facts.append(bad.collected_facts[0].duplicate())
	_expect(not profile.validate(bad), "duplicate collected IDs rejected")
	bad = snapshot.duplicate(true)
	bad.collected_facts[0].id = "unknown"
	_expect(not profile.validate(bad), "unknown collected fact rejected")
	saves.clear_save()
	# Enter navigation tests with a fresh journey but retained personal cards.
	state.reset()

func _test_journey_safety() -> void:
	var path: String = saves.save_path
	state.reset()
	_expect(saves.new_game(), "safety fixture starts normally")
	var good := {"version": 5, "state": state.snapshot()}
	_write(path + ".bak", good)
	var backup_bytes := FileAccess.get_file_as_bytes(path + ".bak")
	_write(path, {"damaged": true})
	var damaged_bytes := FileAccess.get_file_as_bytes(path)
	var recovered: Dictionary = saves.peek_save()
	_expect(recovered.ok and recovered.get("recovered", false), "damaged primary recovers valid backup through peek")
	_expect(FileAccess.get_file_as_bytes(path + ".bak") == backup_bytes and saves._read(path).ok, "recovery preserves backup and restores readable primary")
	var preserved := false
	for name in DirAccess.get_files_at(folder):
		if name.begins_with("save.json.corrupt.") and FileAccess.get_file_as_bytes(folder + name) == damaged_bytes:
			preserved = true
	_expect(preserved and saves.load_game() and state.snapshot() == good.state, "corrupt bytes quarantined and backup continues exact journey")
	DirAccess.remove_absolute(path)
	_expect(saves.peek_save().ok and saves.load_game(), "missing primary also recovers backup")
	_expect(saves.clear_save(), "normal journey clear succeeds")
	_write(path, {"damaged": true})
	app._build_page()
	_expect(saves.peek_save().status == "corrupt" and app.buttons.journey.text == app.words.save_unreadable, "damaged save has explicit home state")
	await _capture_save_state("corrupt")
	app.buttons.journey.pressed.emit()
	_expect(is_instance_valid(app._modal) and FileAccess.get_file_as_bytes(path) == damaged_bytes and not is_instance_valid(app.game), "ordinary start cannot discard corrupt save")
	await _capture_save_state("confirm")
	app.buttons.cancel.pressed.emit()
	_expect(FileAccess.get_file_as_bytes(path) == damaged_bytes, "cancel preserves corrupt original")
	app.buttons.journey.pressed.emit()
	app.buttons.confirm.pressed.emit()
	await _frames(12)
	_expect(is_instance_valid(app.game) and saves.peek_save().ok, "confirmed corrupt restart creates playable journey")
	app.pause_game()
	app.return_home()
	await _frames(12)
	_expect(saves.clear_save(), "normal new journey can be cleared")
	_write(path, {"version": 6, "state": {"new_schema": true}})
	_write(path + ".bak", good)
	var future_bytes := FileAccess.get_file_as_bytes(path)
	var before: Dictionary = state.snapshot()
	var personal_bytes := FileAccess.get_file_as_bytes(profile.profile_path)
	_expect(saves.peek_save().status == "future" and saves.read_only, "version six enters read-only protection before schema validation")
	_expect(not saves.load_game() and not saves.new_game() and not saves.save_game() and not saves.clear_save(), "future journey refuses load reset overwrite and clear")
	_expect(state.snapshot() == before and FileAccess.get_file_as_bytes(path) == future_bytes and FileAccess.get_file_as_bytes(path + ".bak") == backup_bytes, "future primary backup and memory remain unchanged")
	app._build_page()
	_expect(app.buttons.journey.disabled and app.buttons.journey.text == app.words.save_future_title, "future save shows explicit protected home state")
	await _capture_save_state("future")
	app.start_journey()
	app.request_restart()
	app._clear_all_data()
	_expect(not is_instance_valid(app.game) and not is_instance_valid(app._modal) and FileAccess.get_file_as_bytes(path) == future_bytes and FileAccess.get_file_as_bytes(profile.profile_path) == personal_bytes, "home start restart and clear-all preserve future save and profile")
	# Remove only test-owned future fixtures; production clearing must remain blocked.
	DirAccess.remove_absolute(path)
	_write(path + ".bak", {"version": 6, "state": {}})
	_expect(saves.peek_save().status == "future" and not saves.save_game() and not saves.clear_save(), "future backup without primary is protected")
	DirAccess.remove_absolute(path + ".bak")
	saves.peek_save()
	state.reset()
	app._build_page()
	print("M6_SAVE_SAFETY PASS backup recovery/quarantine/future v6/home confirmation")

func _capture_save_state(kind: String) -> void:
	if not "--capture-save-states" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png("res://build/m6-save-" + kind + ".png") == OK, "save safety UI screenshot: " + kind)

func _test_navigation() -> void:
	_expect(app.page == "home" and not is_instance_valid(app.game), "startup goes home without creating journey")
	var unavailable_tap := InputEventMouseButton.new()
	unavailable_tap.button_index = MOUSE_BUTTON_LEFT
	app._world_tile_input(unavailable_tap, app.buttons.world_marker)
	_expect(app._toast.text == app.words.on_the_way and not is_instance_valid(app.game), "coming-soon body tap provides feedback without navigation")
	_expect(not saves.peek_save().ok and app.buttons.journey.text == app.words.start, "no journey shows start")
	var initial: int = profile.data.stats.journeys_started
	var facts_before: Array = profile.snapshot().collected_facts
	app.buttons.journey.pressed.emit()
	await _frames(12)
	_expect(is_instance_valid(app.game) and app.game.chapter.sequence.active, "start opens forest prologue")
	_expect(profile.data.stats.journeys_started == initial + 1, "start counted exactly once")
	app.game.chapter.sequence.advance()
	await _frames(20)
	app.game.chapter.sequence.advance()
	var intro: int = state.get_progress().intro_index
	app.pause_game()
	_expect(paused and app.paused and app.game.player.joystick.finger == -1 and not app.game.player.sprint_requested, "pause freezes game and clears held controls")
	app.return_home()
	await _frames(12)
	_expect(app.page == "home" and not paused and not is_instance_valid(app.game), "return home saves and frees forest")
	_expect(saves.peek_save().ok and app.buttons.journey.text == app.words.continue_act % 1, "existing journey shows continue")
	app.continue_journey()
	await _frames(12)
	_expect(app.game.chapter.sequence.active and app.game.chapter.sequence.index == intro, "unfinished prologue resumes same sentence")
	app.game.chapter.sequence._finish()
	var wish: String = state.snapshot().wish
	app.pause_game()
	app.return_home()
	await _frames(12)
	app.continue_journey()
	await _frames(12)
	_expect(not app.game.chapter.sequence.active and state.snapshot().wish == wish, "completed prologue never replays")
	_expect(profile.data.stats.journeys_started == initial + 1, "continue does not increment starts")
	var seconds: float = profile.data.stats.total_play_seconds
	await _frames(12)
	_expect(profile.data.stats.total_play_seconds > seconds, "active foreground forest counts time")
	app.pause_game()
	seconds = profile.data.stats.total_play_seconds
	await _frames(12)
	_expect(profile.data.stats.total_play_seconds == seconds, "pause excludes play time")
	app.request_restart()
	app.buttons.cancel.pressed.emit()
	_expect(state.has_event("prologue_done") and app.paused, "cancel restart preserves current journey")
	app.request_restart()
	app.buttons.confirm.pressed.emit()
	await _frames(12)
	_expect(app.game.chapter.sequence.active and not state.has_event("prologue_done") and state.get_event_log().is_empty(), "confirmed restart clears journey and reopens prologue")
	_expect(profile.data.collected_facts == facts_before and profile.data.stats.journeys_started == initial + 2, "restart retains cards and counts once")
	app.go_back()
	_expect(app.paused, "forest back opens pause")
	app.go_back()
	_expect(not app.paused and not paused, "back again resumes")
	app.pause_game()
	app.return_home()
	await _frames(12)
	seconds = profile.data.stats.total_play_seconds
	await _frames(12)
	_expect(profile.data.stats.total_play_seconds == seconds, "home excludes play time")
	# A failed journey save must keep the only in-memory forest alive.
	app.continue_journey()
	await _frames(12)
	app.pause_game()
	DirAccess.make_dir_absolute(saves.save_path + ".tmp")
	app.return_home()
	_expect(is_instance_valid(app.game) and app.paused, "save failure refuses destructive navigation")
	DirAccess.remove_absolute(saves.save_path + ".tmp")
	app.return_home()
	await _frames(12)
	_expect(app.page == "home", "save retry permits return")
	app.continue_journey()
	await _frames(12)
	app.pause_game()
	profile.read_only = true
	app.return_home()
	await _frames(12)
	_expect(app.page == "home" and profile.read_only, "protected future profile does not trap player in forest")
	profile.read_only = false

func _test_cards_and_pages() -> void:
	app.navigate("cards")
	await _frames(12)
	_expect(app.buttons.has("fact_fox_scent") and app.buttons.has("fact_hare_eyes"), "grid contains collected and undiscovered cards")
	var unknown: Button = app.buttons.fact_hare_eyes
	var texts: Array[String] = []
	for child in unknown.get_children():
		if child is Label:
			texts.append(child.text)
	_expect(app.words.not_found in texts and not "两侧的眼睛" in texts and not state.get_fact("hare_eyes").text in texts, "unknown card contains hint but no answer")
	app.open_card(0)
	await _frames(12)
	_expect(app.page == "card" and not app.card_back, "collected card opens front")
	app.flip_card()
	await _frames(28)
	_expect(app.card_back and not app._flipping, "card flip completes")
	texts.clear()
	for child in app._card_panel.get_children():
		if child is Label:
			texts.append(child.text)
	_expect("\n".join(texts).contains(app.words.imported_date), "legacy back displays unknown date honestly")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	app._card_gui_input(tap)
	await _frames(28)
	_expect(not app.card_back, "tapping card body flips as well as button")
	app._cycle_card(1)
	_expect(app.card_index == 1 and not app.card_back, "next cycles collected cards only")
	app.go_back()
	await _frames(12)
	_expect(app.page == "cards", "detail back goes to grid")
	app.go_back()
	await _frames(12)
	_expect(app.page == "home", "grid back goes home")
	app.navigate("profile")
	await _frames(12)
	app._nickname.text = "小旅人"
	app._select_avatar("star")
	app._save_identity()
	_expect(profile.data.nickname == "小旅人" and profile.data.avatar_id == "star", "local identity editor saves")
	app.navigate("journals")
	await _frames(12)
	_expect(app.buttons.has("journal_0"), "existing journal listed read-only")
	var journals: Array = profile.snapshot().journals
	app._open_journal(0)
	await _frames(12)
	_expect(app.page == "journal" and profile.data.journals == journals, "reader reuses text sequence without writing journal")
	app.go_back()
	await _frames(12)
	app.go_back()
	await _frames(12)
	app.go_back()
	await _frames(12)
	app.go_back()
	_expect(is_instance_valid(app._modal), "home back requests exit confirmation")
	app.buttons.cancel.pressed.emit()
	_expect(not is_instance_valid(app._modal), "exit can be cancelled")
	var nodes := get_node_count()
	for index in 3:
		app.navigate("cards")
		await _frames(12)
		app.go_back()
		await _frames(12)
	_expect(get_node_count() == nodes, "page cycles do not leak nodes")

func _test_clear_all() -> void:
	app.navigate("settings")
	await _frames(12)
	var saved_facts: Array = profile.snapshot().collected_facts
	app.request_clear_all()
	app.buttons.cancel.pressed.emit()
	_expect(profile.data.collected_facts == saved_facts, "first clear confirmation cancel retains data")
	app.request_clear_all()
	app.buttons.confirm.pressed.emit()
	_expect(profile.data.collected_facts == saved_facts and is_instance_valid(app._modal), "first confirmation cannot delete data")
	app.buttons.cancel.pressed.emit()
	_expect(profile.data.collected_facts == saved_facts, "second cancel retains data")
	_write(profile.profile_path + ".corrupt.fixture", {})
	_write(saves.save_path + ".corrupt.fixture", {})
	app.request_clear_all()
	app.buttons.confirm.pressed.emit()
	app.buttons.confirm.pressed.emit()
	_expect(app.page == "home" and profile.data.collected_facts.is_empty() and profile.data.journals.is_empty() and not saves.peek_save().ok, "two confirmations clear both layers")
	_expect(not FileAccess.file_exists(profile.profile_path + ".corrupt.fixture") and FileAccess.file_exists(saves.save_path + ".corrupt.fixture"), "clear all retains quarantined journey originals")
