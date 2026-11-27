extends SceneTree

## ui_budget — cold start, memory peak and repeated-switch memory drift.
## Numbers are desktop-side; the device equivalents come from logcat + dumpsys.

const ProfileScript = preload("res://scripts/core/profile_service.gd")

var folder := "user://ui-budget/"
var _boot_ms := 0

func _initialize() -> void:
	_boot_ms = Time.get_ticks_msec()
	call_deferred("_run")

func _mem() -> float:
	return OS.get_static_memory_usage() / 1048576.0

func _objects() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_COUNT))

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _run() -> void:
	var profile: Node = root.get_node("ProfileService")
	var state: Node = root.get_node("WorldState")
	var saves: Node = root.get_node("SaveService")
	profile.configure(state, folder + "profile.json")
	saves.configure(state, folder + "save.json")
	ProfileScript.erase_family(profile.profile_path)
	profile.load_profile()

	var baseline_mem := _mem()
	var baseline_objects := _objects()
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	await _frames(2)
	var ready_ms := Time.get_ticks_msec()
	var shell: Control = current_scene
	var cold_mem := _mem()
	print("BUDGET cold_start_ms=%d mem_at_ready_mb=%.1f objects_at_ready=%d baseline_mem_mb=%.1f" % [
		ready_ms, cold_mem, _objects(), baseline_mem])

	var peak := cold_mem
	for index in 100:
		shell.pages["world"].activate(true) if index % 2 == 0 else null
		var router: Node = root.get_node("UIRouter")
		router.go(["world", "create", "codex", "journal", "profile"][index % 5])
		if index % 10 == 0:
			await process_frame
			peak = maxf(peak, _mem())
	await _frames(6)
	print("BUDGET switch100 mem_mb=%.1f peak_mb=%.1f objects=%d" % [_mem(), peak, _objects()])

	for index in 40:
		shell._open_world_detail("fox")
		await _frames(2)
		shell._sheet.close()
		await _frames(2)
	await _frames(30)
	print("BUDGET sheet40_settled mem_mb=%.1f objects=%d" % [_mem(), _objects()])

	shell._open_fact("fox_scent")
	await _frames(6)
	shell._switch_card_tab(1)
	await _frames(4)
	shell._sheet.close()
	await _frames(10)
	print("BUDGET card_tabs mem_mb=%.1f objects=%d" % [_mem(), _objects()])

	print("BUDGET_DONE wall_ms=%d" % (Time.get_ticks_msec() - _boot_ms))
	quit(0)
