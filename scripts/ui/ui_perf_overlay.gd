extends Label

## Debug perf overlay: frame rate and frame interval, hidden by default.
## Enabled by tapping the version row five times in 关于 (spec §性能浮层).
## Samples are flushed to user://ui_perf.log so the numbers survive the session.

var _samples: Array[float] = []
var _accum := 0.0
var _last_frame_usec := 0
var _log_path := "user://ui_perf.log"

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -260
	offset_top = 14
	offset_right = -20
	offset_bottom = 84
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", 13)
	add_theme_color_override("font_color", Color("#D9823B"))
	var backdrop := Panel.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_theme_stylebox_override("panel", UITheme.flat_box(Color(0.98, 0.95, 0.88, 0.72), "sm"))
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)

func toggle() -> void:
	visible = not visible
	_last_frame_usec = 0
	_samples.clear()

func _process(delta: float) -> void:
	if not visible:
		return
	var tick := Time.get_ticks_usec()
	if _last_frame_usec > 0:
		_samples.append(float(tick - _last_frame_usec) / 1000.0)
	_last_frame_usec = tick
	if _samples.is_empty():
		return
	if _samples.size() > 600:
		_samples.remove_at(0)
	_accum += delta
	if _accum < 0.2:
		return
	_accum = 0.0
	var total := 0.0
	for value in _samples:
		total += value
	var avg: float = total / maxf(1.0, float(_samples.size()))
	var sorted := _samples.duplicate()
	sorted.sort()
	var p95: float = sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else avg
	text = "fps %d\n帧 %0.1fms  95%% %0.1fms" % [Engine.get_frames_per_second(), avg, p95]

func flush() -> void:
	if _samples.is_empty():
		return
	var total := 0.0
	for value in _samples:
		total += value
	var sorted := _samples.duplicate()
	sorted.sort()
	var avg: float = total / float(_samples.size())
	var p95: float = sorted[int(float(sorted.size()) * 0.95)]
	var file := FileAccess.open(_log_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(_log_path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line("%s samples=%d avg_ms=%.2f p95_ms=%.2f fps=%.1f" % [
		Time.get_datetime_string_from_system(), _samples.size(), avg, p95, 1000.0 / maxf(0.1, avg)])
	file.close()
	_samples.clear()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_last_frame_usec = 0
