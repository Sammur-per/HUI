extends Node

var world: Node2D
var squirrel: SquirrelVisual
var acorn: AcornPatch
var choice_panel: ChoicePanel
var ui: Node
var _state: Node
var _saves: Node
var _data: Dictionary
var _tuning: Dictionary
var _hint_left := 0.0
var _reaction_left := 0.0
var _reacting := false
var _choosing := false
var _movement_locked := false
var _pending_save := false
var _retry_left := 0.0
var _focused := true

func configure(forest: Node2D, tuning: Dictionary) -> void:
	world = forest
	ui = world.chapter
	_tuning = tuning
	_data = Act2Data.load_all()
	_state = get_node("/root/WorldState")
	_saves = get_node("/root/SaveService")
	var definition: Dictionary
	for item in _data.interactables.objects:
		if item.id == _data.act.acorn_id:
			definition = item
	acorn = AcornPatch.new()
	acorn.configure(definition)
	world.get_node("Actors").add_child(acorn)
	ui._interaction.objects.append(acorn)
	squirrel = SquirrelVisual.new()
	squirrel.position = Vector2(_data.act.squirrel_position[0], _data.act.squirrel_position[1])
	squirrel.configure(tuning.act2, acorn.position, _data.act.rustle_points)
	world.get_node("Actors").add_child(squirrel)
	choice_panel = ChoicePanel.new()
	choice_panel.configure(tuning.choice, _data.act.choices)
	choice_panel.selected.connect(choose)
	world.get_node("HUD").add_child(choice_panel)
	ui.bubble.finished.connect(_dialogue_finished)
	ui.scent.source_ranges[acorn.data.id] = tuning.act2.acorn_scent_radius
	_state.state_replaced.connect(_restore)
	_state.act_changed.connect(_act_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_restore()

func _layout() -> void:
	choice_panel.place(ui.interact_button.position + ui.interact_button.size / 2)

func _movement(enabled: bool) -> void:
	_movement_locked = not enabled
	ui._world_input(enabled)
	# Keep familiar control locations visible while only movement is suspended.
	world.get_node("HUD/VirtualJoystick").show()
	world.get_node("HUD/SprintButton").show()

func _restore() -> void:
	choice_panel.close_silent()
	_choosing = false
	_reacting = false
	_pending_save = false
	if _movement_locked and not ui.sequence.active:
		_movement(true)
	var progress: Dictionary = _state.get_progress(2)
	acorn.set_remaining(1 if progress.acorn_present else 0)
	squirrel.mode = ("smooth_soil" if progress.choice == "take" else "thanks") if progress.choice_done else "dig"
	_act_changed(_state.get_act())
	if _state.get_act() == 2:
		if progress.choice_done:
			_start_reaction()
		elif _state.has_event("met_squirrel") and not progress.dialogue_done:
			_show_mutter()

func _act_changed(act: int) -> void:
	if act != 2:
		choice_panel.close_silent()
		_choosing = false
		_reacting = false
		_pending_save = false
		if _movement_locked and not ui.sequence.active:
			_movement(true)
	squirrel.visible = act == 2 or (act == 3 and _state.get_progress(2).choice_done)
	acorn.visible = squirrel.visible
	ui.scent.source_enabled[acorn.data.id] = act == 2 and acorn.remaining > 0
	_hint_left = _tuning.act2.entry_hint_seconds if act == 2 else (_tuning.act1.continuation_seconds if act == 3 else 0)
	_update_ui()

func _record(id: String) -> bool:
	return false if _state.has_event(id) else _state.log_event(id, _data.act.text.events[id])

func _show_mutter() -> void:
	_record("met_squirrel")
	ui.bubble.speak(_data.dialogue[_data.act.dialogue_id], squirrel)
	_saves.save_game()

func _dialogue_finished() -> void:
	if _state.get_act() != 2:
		return
	if _reacting:
		_finish_act()
	elif _state.has_event("met_squirrel"):
		_state.update_progress("dialogue_done", true, 2)
		squirrel.mode = "dig"
		_saves.save_game()

func sniff() -> bool:
	if _state.get_act() != 2 or ui.sequence.active or not ui.scent.activate():
		return false
	_detect_scent()
	print("HUI_SCENT activated particles=", _tuning.scent.max_particles)
	return true

func _detect_scent() -> void:
	if ui.scent.active and ui.scent.source_visible(acorn.data.id) and _state.has_event("met_squirrel") and _record("smelled_acorn"):
		_saves.save_game()

func open_choice() -> bool:
	var progress: Dictionary = _state.get_progress(2)
	if _state.get_act() != 2 or _choosing or progress.choice_done or not progress.dialogue_done or not _state.has_event("smelled_acorn"):
		return false
	if ui._interaction.nearest(world.player.position) != acorn:
		return false
	_choosing = true
	_movement(false)
	choice_panel.open()
	_update_ui()
	return true

func choose(id: String) -> bool:
	if not _choosing or _state.get_act() != 2 or _state.get_progress(2).choice_done:
		return false
	var option: Dictionary = {}
	for item in _data.act.choices:
		if item.id == id:
			option = item
	if option.is_empty():
		return false
	var snapshot: Dictionary = _state.snapshot()
	if snapshot.food_count + option.food_count_delta > 2147483647:
		return false
	var progress: Dictionary = snapshot.act_progress
	progress["2"] = {"dialogue_done": true, "choice_done": true, "choice": id, "acorn_present": false}
	_state.set_value("food_count", snapshot.food_count + option.food_count_delta)
	_state.set_value("left_acorn_for_squirrel", option.left_acorn_for_squirrel)
	_state.set_value("act_progress", progress)
	_record(option.event_id)
	_choosing = false
	choice_panel.close_silent()
	acorn.set_remaining(0)
	ui.scent.source_enabled[acorn.data.id] = false
	_movement(true)
	_pending_save = not _saves.save_game()
	_retry_left = _tuning.act2.save_retry_seconds
	if not _pending_save:
		_start_reaction()
	print("HUI_CHOICE selected=", id, " food_count=", _state.snapshot().food_count, " saved=", not _pending_save)
	_update_ui()
	return true

func _start_reaction() -> void:
	_reacting = true
	var id: String = _state.get_progress(2).choice
	for option in _data.act.choices:
		if option.id != id:
			continue
		squirrel.mode = option.reaction
		if option.has("dialogue_id"):
			ui.bubble.speak(_data.dialogue[option.dialogue_id], squirrel)
		else:
			ui.bubble.active = false
			ui.bubble.hide()
			_reaction_left = _tuning.act2.take_reaction_seconds

func _finish_act() -> void:
	if not _reacting or _state.get_act() != 2:
		return
	_reacting = false
	_record("act2_done")
	_state.change_act(int(_data.act.next_act))
	print("HUI_ACT2 complete choice=", _state.get_progress(2).choice)

func _update_ui() -> void:
	if _state.get_act() < 2 or (_state.get_act() >= 3 and is_instance_valid(world.act3)):
		return
	ui.sniff_button.show()
	ui.sniff_button.available = not ui.scent.active and ui.scent.cooldown <= 0
	ui.sniff_button.cooldown_fraction = ui.scent.cooldown / maxf(0.001, _tuning.scent.cooldown_seconds)
	ui.sniff_button.breathing = false
	ui.sniff_button.queue_redraw()
	var object: Node2D = ui._interaction.nearest(world.player.position)
	var eligible := false
	if object != null:
		if object == acorn:
			eligible = _state.get_act() == 2 and _state.get_progress(2).dialogue_done and _state.has_event("smelled_acorn")
		else:
			eligible = _state.has_event("smelled_berry")
	ui.interact_button.visible = eligible and not _choosing
	if object != null:
		ui.interact_button.caption = object.data.prompt
	ui.interact_button.available = ui._debounce <= 0
	ui.interact_button.queue_redraw()
	ui._hint.visible = ui._feedback_left > 0
	ui._hint.text = ui._data.act.text.ate_feedback
	ui._continuation.visible = _hint_left > 0
	ui._continuation.text = _data.act.text.entry_hint if _state.get_act() == 2 else _data.act.text.continuation
	ui._continuation.modulate.a = minf(1, _hint_left)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true

func _process(delta: float) -> void:
	if not is_instance_valid(world) or _data.is_empty() or not _focused:
		return
	if _state.get_act() >= 2:
		_hint_left = maxf(0, _hint_left - delta)
		_update_ui()
	if _state.get_act() != 2:
		return
	var progress: Dictionary = _state.get_progress(2)
	if not _state.has_event("met_squirrel") and world.player.position.distance_to(squirrel.position) <= _tuning.act2.squirrel_trigger_radius:
		squirrel.mode = "talk"
		_show_mutter()
	_detect_scent()
	if _pending_save:
		_retry_left -= delta
		if _retry_left <= 0:
			_retry_left = _tuning.act2.save_retry_seconds
			if _saves.save_game():
				_pending_save = false
				_start_reaction()
	if _reacting and progress.choice == "take":
		_reaction_left -= delta
		if _reaction_left <= 0:
			_finish_act()
