class_name HomeData
extends RefCounted

const AVATARS := ["paw", "leaf", "ripple", "acorn", "moon", "star"]
const ICONS := AVATARS + ["scent", "eyes", "hearing", "marker", "tree"]

static func worlds() -> Array:
	return WorldData.read_json("res://data/worlds.json").get("worlds", [])

static func text() -> Dictionary:
	return WorldData.read_json("res://data/ui_text.json")

static func validate_worlds(value: Variant) -> bool:
	if not value is Dictionary or value.keys() != ["worlds"] or not value.worlds is Array or value.worlds.is_empty():
		return false
	var seen := {}
	for item in value.worlds:
		if not item is Dictionary or item.size() != 7:
			return false
		for key in ["id", "name", "subtitle", "icon_id"]:
			if not item.get(key) is String or item[key].strip_edges().is_empty():
				return false
		if seen.has(item.id) or not item.icon_id in ICONS or not item.get("playable") is bool:
			return false
		seen[item.id] = true
		if item.get("duration_seconds") != null and (not WorldData.number(item.duration_seconds, 1, 86400) or float(item.duration_seconds) != floorf(item.duration_seconds)):
			return false
		if item.playable:
			if not item.get("entry_scene") is String or not item.entry_scene.begins_with("res://scenes/") or not ResourceLoader.exists(item.entry_scene):
				return false
		elif item.get("entry_scene") != null:
			return false
	return seen.has("autumn_forest")

static func validate_tuning(value: Dictionary) -> bool:
	var ranges := {
		"home": {"margin": [24, 80], "header_height": [48, 100], "title_size": [90, 180], "body_font_size": [18, 30], "small_font_size": [16, 24], "button_height": [48, 80], "world_card_width": [230, 340], "world_card_height": [300, 390], "card_gap": [12, 32], "leaf_count": [0, 8], "leaf_speed": [4, 40], "ripple_speed": [0.05, 0.5], "sample_interval_seconds": [5, 30], "profile_flush_seconds": [2, 30]},
		"cards": {"grid_columns": [1, 3], "card_height": [170, 240], "gap": [12, 32], "detail_width": [560, 800], "detail_height": [360, 480], "flip_seconds": [0.2, 0.8], "icon_size": [48, 100]},
		"profile_ui": {"content_width": [800, 1100], "avatar_size": [48, 80], "stat_height": [80, 130]},
		"pause_ui": {"button_size": [48, 72], "top_margin": [12, 60], "side_margin": [12, 60], "menu_width": [360, 560], "menu_height": [340, 440]},
		"modal_ui": {"width": [460, 700], "height": [280, 420], "padding": [20, 40]},
		"page_transition": {"duration_seconds": [0.2, 1.2]}
	}
	for group in ranges:
		if not value.get(group) is Dictionary:
			return false
		for key in ranges[group]:
			var limits: Array = ranges[group][key]
			if not WorldData.number(value[group].get(key), limits[0], limits[1]):
				return false
	return float(value.home.leaf_count) == floorf(value.home.leaf_count) and float(value.cards.grid_columns) == floorf(value.cards.grid_columns)

static func validate_text(value: Dictionary) -> bool:
	for key in ["save_unreadable", "save_corrupt", "save_corrupt_restart", "save_future_title", "save_future"]:
		if not value.get(key) is String or value[key].strip_edges().is_empty():
			return false
	for key in ["home_title", "slogan", "worlds", "soon", "on_the_way", "wish_placeholder", "start", "door_start", "door_continue", "door_new", "explore", "my_journey", "knowledge_shelf", "continue_act", "restart", "restart_title", "restart_body", "confirm", "cancel", "back", "profile", "settings", "knowledge", "knowledge_count", "records", "records_empty", "collected_count", "not_found", "unverified", "flip", "front", "card_help", "source_line", "world_act_line", "date_line", "imported_date", "previous", "next", "pause", "resume", "home", "pause_title", "volume", "clear_all", "clear_title", "clear_body", "clear_second_title", "clear_second_body", "clear_done", "clear_failed", "clear_partial", "clear_future", "exit_title", "exit_body", "exit", "save_failed", "profile_readonly", "nickname", "nickname_hint", "save", "name_invalid", "avatar", "saved", "journeys_started", "journeys_completed", "play_time", "time_format", "minutes", "records_date", "page_count"]:
		if not value.get(key) is String or value[key].strip_edges().is_empty():
			return false
	for id in AVATARS:
		if not value.get("avatar_" + id) is String:
			return false
	return true
