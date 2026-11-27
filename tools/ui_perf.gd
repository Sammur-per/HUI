extends SceneTree

## ui_perf — transition timing and frame pacing for the new shell (desktop, windowed).
## Measures wall-clock durations of the spec'd transitions and the frame interval
## p95/max while they run.

var state: Node
var saves: Node
var profile: Node
var router: Node
var shell: Control
var folder := "user://ui-perf/"
var _deltas: Array[float] = []
var _last := 0

func _initialize() -> void:
	call_deferred("_run")

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _tick() -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_deltas.append(float(now - _last) / 1000.0)
	_last = now

func _reset_stats() -> void:
	_deltas.clear()
	_last = Time.get_ticks_usec()

func _stats() -> Dictionary:
	if _deltas.is_empty():
		return {"p95": 0.0, "max": 0.0, "n": 0}
	var sorted := _deltas.duplicate()
	sorted.sort()
	return {
		"p95": sorted[mini(int(float(sorted.size()) * 0.95), sorted.size() - 1)],
		"max": sorted[sorted.size() - 1],
		"n": _deltas.size(),
	}

## 等到某个值连续 3 帧不变（用于测量弹出/滑入这类位移动画的真实时长）
func _wait_stable(read: Callable, timeout_ms := 4000) -> float:
	var started := Time.get_ticks_msec()
	var last: Vector2 = read.call()
	var stable := 0
	while true:
		await process_frame
		_tick()
		var now: Vector2 = read.call()
		stable = stable + 1 if now.distance_to(last) < 0.01 else 0
		last = now
		if stable >= 3:
			break
		if Time.get_ticks_msec() - started > timeout_ms:
			break
	return float(Time.get_ticks_msec() - started)

func _wait_until(check: Callable, timeout_ms := 4000) -> float:
	var started := Time.get_ticks_msec()
	while not bool(check.call()):
		await process_frame
		_tick()
		if Time.get_ticks_msec() - started > timeout_ms:
			break
	return float(Time.get_ticks_msec() - started)

func _run() -> void:
	state = root.get_node("WorldState")
	saves = root.get_node("SaveService")
	profile = root.get_node("ProfileService")
	router = root.get_node("UIRouter")
	profile.configure(state, folder + "profile.json")
	saves.configure(state, folder + "save.json")
	profile.load_profile()
	saves.clear_save()
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	await _frames(30)
	shell = current_scene
	shell._transition.set("visible", false)

	# 导航页切换
	_reset_stats()
	var t0 := Time.get_ticks_msec()
	router.go("codex")
	await _wait_until(func() -> bool: return shell.pages["codex"].modulate.a >= 0.99)
	var nav_ms := float(Time.get_ticks_msec() - t0)
	var nav := _stats()
	print("PERF nav_ms=%d p95_ms=%.2f max_ms=%.2f frames=%d target=%d" % [nav_ms, nav["p95"], nav["max"], nav["n"], int(UITheme.motion("nav_ms", 220))])

	# 半页弹出
	await _frames(20)
	_reset_stats()
	t0 = Time.get_ticks_msec()
	shell._open_world_detail("fox")
	# 等到面板真正停到位（is_open 在动画开始时就为真，不能用来计时）
	await _wait_stable(func() -> Vector2: return shell._sheet._panel.position)
	var sheet_ms := float(Time.get_ticks_msec() - t0)
	var sheet := _stats()
	print("PERF sheet_ms=%d p95_ms=%.2f max_ms=%.2f target=%d" % [sheet_ms, sheet["p95"], sheet["max"], int(UITheme.motion("sheet_ms", 280))])
	shell._sheet.close()
	await _frames(20)

	# 进入世界：封面 320 + 洄纹 450 + 线程加载
	_reset_stats()
	t0 = Time.get_ticks_msec()
	shell._world_id = "fox"
	shell._start_new_journey()
	await _wait_until(func() -> bool: return shell._transition.is_active(), 2000)
	await _wait_until(func() -> bool: return not shell._transition.is_active(), 4000)
	var anim_ms := float(Time.get_ticks_msec() - t0)
	var anim := _stats()
	await _wait_until(func() -> bool: return is_instance_valid(shell.game), 12000)
	var enter_ms := float(Time.get_ticks_msec() - t0)
	var enter := _stats()
	print("PERF enter_anim_ms=%d anim_p95=%.2f anim_max=%.2f budget_ms=%d" % [anim_ms, anim["p95"], anim["max"],
		int(UITheme.motion("enter_cover_ms", 320) + UITheme.motion("enter_ripple_ms", 450))])
	print("PERF enter_total_ms=%d total_p95=%.2f total_max=%.2f instantiate_ms=%.1f" % [enter_ms, enter["p95"], enter["max"], shell._last_instantiate_ms])
	shell._free_game()
	router.game_active = false
	await _frames(10)

	# 连点 100 次
	_reset_stats()
	t0 = Time.get_ticks_msec()
	var order := ["world", "create", "codex", "journal", "profile"]
	for index in 100:
		router.go(order[index % order.size()])
		_tick()
	var burst := _stats()
	print("PERF burst_ms=%d p95_ms=%.2f max_ms=%.2f pages=%d final=%s" % [
		Time.get_ticks_msec() - t0, burst["p95"], burst["max"], burst["n"], String(router.current)])

	print("PERF_DONE engine=", Engine.get_version_info().string)
	quit(0)
