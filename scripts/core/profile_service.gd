extends Node

signal changed

const VERSION := 1
const KEYS := ["version", "nickname", "avatar_id", "collected_facts", "journals", "stats", "settings"]
var profile_path := "user://profile.json"
var data: Dictionary = defaults()
var read_only := false
var dirty := false
var _state: Node
var _busy := false
var _fact_ids: Array = []
var _world_ids: Array = []

static func defaults() -> Dictionary:
	return {"version": VERSION, "nickname": "旅人", "avatar_id": "paw", "collected_facts": [], "journals": [], "stats": {"journeys_started": 0, "journeys_completed": 0, "total_play_seconds": 0.0}, "settings": {"master_volume": 1.0}}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	configure(get_node("/root/WorldState"))
	load_profile()
	var saves := get_node("/root/SaveService")
	var journey: Dictionary = saves.peek_save()
	if journey.get("ok", false):
		merge_legacy_facts(journey.state.discovered_facts)

func configure(state: Node, path := "user://profile.json") -> void:
	if is_instance_valid(_state) and _state.fact_discovered.is_connected(_discovered):
		_state.fact_discovered.disconnect(_discovered)
	_state = state
	profile_path = path
	_fact_ids = FactsData.load_all().facts.map(func(f: Dictionary): return f.id)
	_world_ids = HomeData.worlds().map(func(w: Dictionary): return w.id)
	_state.fact_discovered.connect(_discovered)

static func exact(value: Variant, keys: Array) -> bool:
	if not value is Dictionary or value.size() != keys.size():
		return false
	for key in keys:
		if not value.has(key):
			return false
	return true

static func valid_nickname(value: Variant) -> bool:
	if not value is String or value != value.strip_edges() or value.length() < 1 or value.length() > 8:
		return false
	for index in value.length():
		if value.unicode_at(index) < 32 or (value.unicode_at(index) >= 127 and value.unicode_at(index) <= 159) or value.unicode_at(index) in [0x2028, 0x2029]:
			return false
	return true

static func valid_date(value: Variant) -> bool:
	if not value is String or RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$").search(value) == null:
		return false
	var year := int(value.substr(0, 4))
	var month := int(value.substr(5, 2))
	var day := int(value.substr(8, 2))
	if year < 1970 or month < 1 or month > 12 or int(value.substr(11, 2)) > 23 or int(value.substr(14, 2)) > 59 or int(value.substr(17, 2)) > 59:
		return false
	var days := [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if day < 1 or day > days[month - 1]:
		return false
	var stamp := Time.get_unix_time_from_datetime_string(value)
	return stamp >= 0 and Time.get_datetime_string_from_unix_time(stamp) + "Z" == value

func validate(value: Variant) -> bool:
	if not exact(value, KEYS) or not WorldData.number(value.version, VERSION, VERSION) or not valid_nickname(value.nickname) or not value.avatar_id in HomeData.AVATARS:
		return false
	if not value.collected_facts is Array or not value.journals is Array:
		return false
	var seen := {}
	for fact in value.collected_facts:
		if not exact(fact, ["id", "first_discovered_at"]) or not fact.id is String or not fact.id in _fact_ids or seen.has(fact.id):
			return false
		if fact.first_discovered_at != null and not valid_date(fact.first_discovered_at):
			return false
		seen[fact.id] = true
	seen.clear()
	for journal in value.journals:
		if not exact(journal, ["id", "world_id", "date", "title", "body", "closing_line", "discovered_fact_ids"]):
			return false
		for key in ["id", "world_id", "title", "body", "closing_line"]:
			if not journal[key] is String or journal[key].strip_edges().is_empty():
				return false
		if seen.has(journal.id) or not journal.world_id in _world_ids or not valid_date(journal.date) or not journal.discovered_fact_ids is Array:
			return false
		seen[journal.id] = true
		var journal_facts := {}
		for id in journal.discovered_fact_ids:
			if not id is String or not id in _fact_ids or journal_facts.has(id):
				return false
			journal_facts[id] = true
	if not exact(value.stats, ["journeys_started", "journeys_completed", "total_play_seconds"]) or not exact(value.settings, ["master_volume"]):
		return false
	for key in ["journeys_started", "journeys_completed"]:
		if not WorldData.number(value.stats[key], 0, 2147483647) or float(value.stats[key]) != floorf(value.stats[key]):
			return false
	return WorldData.number(value.stats.total_play_seconds, 0, 1e12) and WorldData.number(value.settings.master_volume, 0, 1)

func snapshot() -> Dictionary:
	return data.duplicate(true)

func _normalize(value: Dictionary) -> Dictionary:
	var normalized := value.duplicate(true)
	normalized.version = int(normalized.version)
	normalized.stats.journeys_started = int(normalized.stats.journeys_started)
	normalized.stats.journeys_completed = int(normalized.stats.journeys_completed)
	normalized.stats.total_play_seconds = float(normalized.stats.total_play_seconds)
	normalized.settings.master_volume = float(normalized.settings.master_volume)
	return normalized

func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "future": false}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"ok": false, "future": false}
	var value: Variant = parser.data
	if value is Dictionary and WorldData.number(value.get("version"), VERSION + 1, 2147483647):
		return {"ok": false, "future": true}
	return {"ok": validate(value), "future": false, "data": value}

func load_profile() -> bool:
	read_only = false
	var primary := read_file(profile_path)
	if primary.future:
		read_only = true
		data = defaults()
		push_warning("HUI_PROFILE future version kept; writes blocked")
		return false
	if primary.ok:
		data = _normalize(primary.data)
		dirty = false
		_apply_volume()
		changed.emit()
		return true
	if FileAccess.file_exists(profile_path):
		var quarantine := profile_path + ".corrupt." + str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(profile_path, quarantine) != OK:
			read_only = true
			push_warning("HUI_PROFILE cannot preserve damaged file; writes blocked")
			return false
	var backup := read_file(profile_path + ".bak")
	if backup.ok:
		data = _normalize(backup.data)
		dirty = true
		var recovered := save_profile()
		_apply_volume()
		changed.emit()
		push_warning("HUI_PROFILE recovered backup")
		return recovered
	if backup.future:
		read_only = true
		return false
	data = defaults()
	dirty = true
	_apply_volume()
	changed.emit()
	return save_profile()

func _failed(reason: String) -> bool:
	_busy = false
	dirty = true
	push_warning("HUI_PROFILE " + reason + "; previous file retained")
	return false

func save_profile() -> bool:
	if _busy or read_only or not validate(data):
		return false
	_busy = true
	if DirAccess.make_dir_recursive_absolute(profile_path.get_base_dir()) != OK:
		return _failed("cannot create directory")
	var temp := profile_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _failed("cannot write temporary file")
	file.store_string(JSON.stringify(data, "", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or not read_file(temp).ok:
		return _failed("temporary verification failed")
	var moved := false
	if FileAccess.file_exists(profile_path):
		if not read_file(profile_path).ok:
			return _failed("primary changed externally")
		if FileAccess.file_exists(profile_path + ".bak") and DirAccess.remove_absolute(profile_path + ".bak") != OK:
			return _failed("cannot rotate backup")
		if DirAccess.rename_absolute(profile_path, profile_path + ".bak") != OK:
			return _failed("cannot rotate primary")
		moved = true
	if DirAccess.rename_absolute(temp, profile_path) != OK:
		if moved:
			DirAccess.rename_absolute(profile_path + ".bak", profile_path)
		return _failed("cannot promote temporary file")
	_busy = false
	dirty = false
	return true

func collected(id: String) -> bool:
	for fact in data.collected_facts:
		if fact.id == id:
			return true
	return false

func first_discovered_at(id: String) -> Variant:
	for fact in data.collected_facts:
		if fact.id == id:
			return fact.first_discovered_at
	return null

func merge_legacy_facts(ids: Array) -> bool:
	var added := false
	for id in ids:
		if id is String and id in _fact_ids and not collected(id):
			data.collected_facts.append({"id": id, "first_discovered_at": null})
			added = true
	if added:
		dirty = true
		changed.emit()
		return save_profile()
	return true

func _discovered(id: String) -> void:
	if id not in _state.get_discovered_facts() or id not in _fact_ids or collected(id):
		return
	data.collected_facts.append({"id": id, "first_discovered_at": Time.get_datetime_string_from_system(true) + "Z"})
	dirty = true
	changed.emit()
	save_profile()

func journey_started() -> bool:
	data.stats.journeys_started = mini(2147483647, int(data.stats.journeys_started) + 1)
	dirty = true
	changed.emit()
	return save_profile()

func add_play_seconds(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0:
		return
	data.stats.total_play_seconds = minf(1e12, data.stats.total_play_seconds + seconds)
	dirty = true

func set_identity(nickname: String, avatar_id: String) -> bool:
	nickname = nickname.strip_edges()
	if not valid_nickname(nickname) or not avatar_id in HomeData.AVATARS:
		return false
	data.nickname = nickname
	data.avatar_id = avatar_id
	dirty = true
	changed.emit()
	return save_profile()

func set_volume(volume: float) -> bool:
	if not WorldData.number(volume, 0, 1):
		return false
	data.settings.master_volume = volume
	dirty = true
	_apply_volume()
	return save_profile()

func _apply_volume() -> void:
	AudioServer.set_bus_volume_linear(0, data.settings.master_volume)

static func erase_family(path: String) -> bool:
	var folder := DirAccess.open(path.get_base_dir())
	if folder == null:
		return not DirAccess.dir_exists_absolute(path.get_base_dir())
	var base := path.get_file()
	var ok := true
	for file in folder.get_files():
		if file == base or file == base + ".bak" or file == base + ".tmp" or file.begins_with(base + ".corrupt."):
			if folder.remove(file) != OK:
				ok = false
	return ok

func clear_all(journey_path: String) -> bool:
	if read_only or read_file(profile_path).future:
		return false
	var saves := get_node("/root/SaveService")
	if journey_path != saves.save_path or not saves.clear_save() or not erase_family(profile_path):
		return false
	data = defaults()
	read_only = false
	dirty = true
	_apply_volume()
	changed.emit()
	return save_profile()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and dirty and not data.is_empty():
		save_profile()
