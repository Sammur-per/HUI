extends Node

## UIRouter — single owner of navigation state, Android back handling and the
## feature registry (data/ui_features.json). It never draws anything; the shell
## listens to its signals.

signal nav_changed(page: String, previous: String)
signal overlay_changed(route: String, opened: bool)
signal quit_requested
signal game_back

const NAV_PAGES := ["world", "create", "codex", "journal", "profile"]
const FEATURES_PATH := "res://data/ui_features.json"

var current: String = "world"
var history: Array[String] = []
var overlay: String = ""
var overlay_history: Array[String] = []

var attached := false
var game_active := false
var world_back := Callable()
var _last_back_usec := -1000000
var _features: Dictionary = {}
var _features_loaded := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	get_window().go_back_requested.connect(_request_back)
	_load_features()

func _load_features() -> void:
	_features_loaded = true
	if not FileAccess.file_exists(FEATURES_PATH):
		push_error("UIRouter: missing " + FEATURES_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FEATURES_PATH))
	if not (parsed is Dictionary):
		push_error("UIRouter: invalid " + FEATURES_PATH)
		return
	for entry in (parsed as Dictionary).get("entries", []):
		if entry is Dictionary:
			_features[String(entry.get("id", ""))] = entry

func feature(id: String) -> Dictionary:
	if not _features_loaded:
		_load_features()
	return _features.get(id, {})

func feature_status(id: String) -> String:
	return String(feature(id).get("status", "ready"))

func feature_note(id: String) -> String:
	return String(feature(id).get("note", ""))

## Status gate used by every entry point: ready → real page, preview/soon → ComingSoon.
func is_available(id: String) -> bool:
	return feature_status(id) == "ready"

# ------------------------------------------------------------------ navigation

func go(page: String, remember := true) -> void:
	if not page in NAV_PAGES:
		push_error("UIRouter: unknown page " + page)
		return
	if page == current:
		return
	var previous := current
	if remember:
		history.append(current)
		if history.size() > 12:
			history.remove_at(0)
	current = page
	nav_changed.emit(current, previous)

func back_to(page: String) -> void:
	if not page in NAV_PAGES or page == current:
		return
	var previous := current
	history.clear()
	current = page
	nav_changed.emit(current, previous)

func open_overlay(route: String) -> void:
	if route.is_empty():
		return
	if not overlay.is_empty():
		overlay_history.append(overlay)
	overlay = route
	overlay_changed.emit(overlay, true)

func close_overlay() -> void:
	if overlay.is_empty():
		return
	var closed := overlay
	overlay = ""
	if not overlay_history.is_empty():
		overlay = overlay_history.pop_back()
	overlay_changed.emit(closed, false)

func has_overlay() -> bool:
	return not overlay.is_empty()

## Android back: overlay first, then page history, then world, then confirm quit.
func handle_back() -> String:
	if game_active:
		game_back.emit()
		return "game"
	if has_overlay():
		close_overlay()
		return "overlay"
	if not history.is_empty():
		var previous: String = history.pop_back()
		var from := current
		current = previous
		nav_changed.emit(current, from)
		return "history"
	if current != "world":
		back_to("world")
		return "world"
	if world_back.is_valid() and world_back.call():
		return "world_landing"
	quit_requested.emit()
	return "quit"

func reset_to_world() -> void:
	history.clear()
	overlay = ""
	overlay_history.clear()
	if current != "world":
		var from := current
		current = "world"
		nav_changed.emit(current, from)

## Only the new shell registers itself; the legacy shell keeps its own back logic.
func attach() -> void:
	attached = true

func _unhandled_input(event: InputEvent) -> void:
	if not attached:
		return
	if event.is_action_pressed("ui_cancel"):
		_request_back()
		get_viewport().set_input_as_handled()

func _request_back() -> void:
	var tick := Time.get_ticks_usec()
	if tick - _last_back_usec < 250000:
		return
	_last_back_usec = tick
	handle_back()
