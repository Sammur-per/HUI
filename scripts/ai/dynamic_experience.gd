class_name HUIDynamicExperience
extends Node
signal event_ready(event: Dictionary)
signal status_changed(message: String)
var session: HUIWorldSession
var generator: HUIWorldGenerator
var busy := false
var last_result: Dictionary = {}
var _queued := false
var _last_activity := ""

func _ready() -> void:
	generator = HUIWorldGenerator.new()
	add_child(generator)
	_last_activity = _activity()

func _activity() -> String:
	return "%d:%d" % [session.actions.size(),session.visits.size()]

func tick() -> void:
	var current := _activity()
	if current != _last_activity:
		_last_activity = current
		_queued = true
	if _queued and not busy and session.elapsed_seconds >= 12 and session.elapsed_seconds-session.last_ai_at >= 30 and session.pending_event().is_empty():
		request_next()

func request_next() -> void:
	if busy:return
	if not session.begin_ai_request():
		_queued = false
		return
	_queued = false
	if not WorldEngine.save_session(session):
		status_changed.emit("旅程尚未安全保存，本次没有发送在线请求。")
		return
	busy = true
	status_changed.emit("林间正在回应你的经历……可继续探索")
	var response := await generator.follow_up(session.spec,session.context())
	busy = false
	last_result = response
	if not is_inside_tree() or session.completed:return
	if not response.ok:
		status_changed.emit(response.error)
		return
	if not session.accept_event(response.event):
		status_changed.emit("这段回应已过时，旅程保持不变。")
		return
	if not WorldEngine.save_session(session):status_changed.emit("回应已到达，保存尚未完成，请暂停后重试。")
	event_ready.emit(response.event)
