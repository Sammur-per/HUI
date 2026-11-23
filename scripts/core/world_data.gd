class_name WorldData
extends RefCounted

static func read_json(path: String) -> Dictionary:
	var parser := JSON.new()
	if not FileAccess.file_exists(path):
		push_error("Missing data file: " + path)
		return {}
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		push_error("Invalid JSON object: " + path)
		return {}
	return parser.data

static func number(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= minimum and value <= maximum

static func point(value: Variant, bounds: Vector2) -> bool:
	return value is Array and value.size() == 2 and number(value[0], 0, bounds.x) and number(value[1], 0, bounds.y)

static func validate_tuning(data: Dictionary) -> bool:
	var ranges := {
		"player": {"move_speed": [30, 500], "collision_radius": [5, 30], "sprint_speed_multiplier": [1, 3], "sprint_accel_time": [0.01, 2], "sprint_decel_time": [0.01, 2]},
		"joystick": {"radius": [48, 140], "knob_radius": [16, 60], "deadzone": [0, 0.8], "margin": [8, 100]},
		"sprint": {"sprint_button_size": [64, 160], "sprint_button_margin": [8, 150]},
		"camera": {"smoothing_speed": [0.5, 30], "zoom": [0.75, 2]},
		"fox": {"height": [50, 160], "walk_frequency": [1, 20], "bob_height": [0, 8], "sway_degrees": [0, 10]},
		"time": {"transition_seconds": [0.1, 10]},
		"act1": {"berry_satiety_gain": [0, 100], "mother_height": [100, 180], "mother_speed": [40, 240], "mother_trigger_radius": [60, 180], "mother_fade_distance": [30, 300], "tutorial_delay": [0, 15], "continuation_seconds": [1, 10], "interaction_debounce": [0.1, 2], "debug_restart_hold": [0.5, 3]},
		"text": {"intro_fade_seconds": [0.1, 2], "advance_guard_seconds": [0.1, 1], "intro_font_size": [24, 40], "dialogue_font_size": [20, 32], "dialogue_fade_seconds": [0.1, 2], "dialogue_hold_seconds": [1, 8]},
		"scent": {"duration_seconds": [2, 12], "cooldown_seconds": [0, 10], "fade_seconds": [0.2, 3], "max_particles": [8, 96], "flow_speed": [30, 250], "darken_strength": [0, 0.3]},
		"act1_ui": {"sniff_size": [64, 120], "sniff_offset_x": [-300, 0], "sniff_offset_y": [-300, -100], "interact_width": [120, 220], "interact_height": [48, 80], "interact_offset_x": [-500, -120], "interact_offset_y": [-300, -100], "hint_offset_y": [-400, -200]},
		"performance": {"target_fps": [30, 120], "sample_interval_seconds": [1, 60]}
	}
	ranges["act2"] = {"squirrel_height": [50, 120], "squirrel_trigger_radius": [60, 200], "dig_cycle_seconds": [0.3, 3], "soil_particles": [0, 24], "rustle_leaves_per_patch": [0, 12], "rustle_amplitude": [0, 8], "acorn_scent_radius": [160, 600], "entry_hint_seconds": [2, 12], "take_reaction_seconds": [1, 8], "save_retry_seconds": [0.5, 10]}
	ranges["act3"] = {"hare_height": [60, 140], "hare_trigger_radius": [60, 160], "hare_alert_interval": [4, 30], "hare_alert_seconds": [1, 6], "ear_cycle_seconds": [0.3, 3], "wait_seconds": [0.5, 10], "pounce_window_seconds": [0.3, 3], "vole_satiety_gain": [0, 100], "guided_scent_radius": [100, 700], "unguided_scent_radius": [100, 700], "guided_scent_strength": [0.2, 1], "unguided_scent_strength": [0.2, 1], "exit_radius": [300, 800], "exit_hold_seconds": [0.5, 5], "entry_hint_seconds": [2, 12], "continuation_seconds": [1, 10], "save_retry_seconds": [0.5, 10], "crouch_scale_y": [0.5, 1], "pounce_seconds": [0.1, 0.8], "pounce_height": [0, 30], "dialogue_offset_x": [-400, 0], "dialogue_offset_y": [0, 160]}
	ranges["choice"] = {"button_width": [140, 240], "button_height": [56, 80], "button_gap": [8, 24], "offset_x": [-100, 0], "offset_y": [-80, 0]}
	ranges["act3"]["hint_offset_y"] = [-190, -60]
	ranges["discovery"] = {"width": [420, 620], "min_height": [80, 140], "font_size": [18, 26], "badge_font_size": [14, 20], "badge_width": [48, 80], "padding": [12, 24], "margin_right": [24, 120], "top": [80, 140], "fade_in_seconds": [0.1, 2], "hold_seconds": [1, 12], "fade_out_seconds": [0.1, 2]}
	for section in ranges:
		if not data.get(section) is Dictionary:
			return false
		for key in ranges[section]:
			var limits: Array = ranges[section][key]
			if not number(data[section].get(key), limits[0], limits[1]):
				return false
	if not data.time.get("tints") is Array or data.time.tints.size() != 5:
		return false
	for tint in data.time.tints:
		if not tint is String or tint.length() != 7 or not tint.begins_with("#") or not Color.html_is_valid(tint):
			return false
	for key in ["guided_offset", "unguided_offset"]:
		var offset: Variant = data.act3.get(key)
		if not offset is Array or offset.size() != 2 or not number(offset[0], -600, 600) or not number(offset[1], -600, 600):
			return false
	return data.joystick.knob_radius < data.joystick.radius

static func validate_map(data: Dictionary) -> bool:
	if not point(data.get("size"), Vector2(8192, 8192)):
		return false
	var bounds := Vector2(data.size[0], data.size[1])
	if bounds.x < 2000 or bounds.y < 1200 or not point(data.get("spawn"), bounds):
		return false
	if not data.get("obstacles") is Array or not number(data.get("decoration_seed"), 0, 2147483647):
		return false
	for item in data.obstacles:
		if not item is Dictionary or not item.get("type") in ["tree", "rock", "water"]:
			return false
		if not point(item.get("position"), bounds):
			return false
		if not number(item.get("radius"), 12, 300) or not number(item.get("variant"), 0, 3):
			return false
	return true
