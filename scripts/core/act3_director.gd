extends Node

var world: Node2D
var ui: Node
var hare: HareVisual
var hole: VoleHole
var choice_panel: ChoicePanel
var hunt := VoleHunt.new()
var _interaction := InteractionController.new()
var _state: Node
var _saves: Node
var _data: Dictionary
var _tuning: Dictionary
var _hint_left := 0.0
var _feedback_left := 0.0
var _feedback := ""
var _outside_left := 0.0
var _pounce_left := 0.0
var _pending_save := false
var _retry_left := 0.0
var _focused := true

func configure(forest: Node2D, tuning: Dictionary) -> void:
	world = forest
	ui = world.chapter
	_tuning = tuning.act3
	_data = Act3Data.load_all()
	_state = get_node("/root/WorldState")
	_saves = get_node("/root/SaveService")
	hunt.configure(_tuning[_data.act.hunt.wait_key], _tuning[_data.act.hunt.window_key])
	hare = HareVisual.new()
	hare.name = "Hare"
	hare.configure(_tuning)
	hare.position = Vector2(_data.act.hare_position[0], _data.act.hare_position[1])
	world.get_node("Actors").add_child(hare)
	hole = VoleHole.new()
	hole.name = "VoleHole"
	hole.configure(Act3Data.definition(_data, _data.act.hole_id))
	world.get_node("Actors").add_child(hole)
	_interaction.objects.append(hole)
	choice_panel = ChoicePanel.new()
	choice_panel.name = "HareChoice"
	choice_panel.configure(tuning.choice, _data.act.choices)
	choice_panel.selected.connect(_apply_choice)
	world.get_node("HUD").add_child(choice_panel)
	ui.bubble.finished.connect(_dialogue_finished)
	_state.state_replaced.connect(_restore)
	_state.act_changed.connect(_act_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_restore()

func _layout() -> void:
	choice_panel.place(ui.interact_button.position + ui.interact_button.size / 2)

func _restore() -> void:
	choice_panel.close_silent()
	_pending_save = false
	_outside_left = 0
	_pounce_left = 0
	_feedback_left = 0
	hunt.reset(_state.get_progress(3).vole_caught)
	_configure_hole()
	_act_changed(_state.get_act())
	var progress: Dictionary = _state.get_progress(3)
	if _state.get_act() == 3 and progress.hare_choice == "listen" and not progress.hare_dialogue_done:
		_show_warning()

func _configure_hole() -> void:
	var guided: bool = _state.snapshot().left_acorn_for_squirrel
	var variant: String = "guided" if guided else "unguided"
	var settings: Dictionary = _data.act.hole_variants[variant]
	hole.position = Act3Data.hole_position(_data.act, _tuning, guided)
	hole.remaining = 0 if hunt.phase == VoleHunt.Phase.CAUGHT else 1
	hole.head_visible = false
	hole.queue_redraw()
	ui.scent.source_ranges[hole.data.id] = _tuning[settings.range_key]
	ui.scent.source_strengths[hole.data.id] = _tuning[settings.strength_key]
	for source in ui.scent._sources:
		if source.id == _data.act.scent_id:
			source.path = Act3Data.scent_path(_data.act, _tuning, guided)

func _act_changed(act: int) -> void:
	if act < 3:
		ui._hint.position.y = world.get_node("HUD/SprintButton").center.y + world.tuning.act1_ui.hint_offset_y
	if act == 3:
		_configure_hole()
	choice_panel.close_silent()
	_outside_left = 0
	_hint_left = _tuning.entry_hint_seconds if act == 3 else (_tuning.continuation_seconds if act == 4 else 0.0)
	hare.visible = act in [3, 4]
	hole.visible = act in [3, 4]
	ui.scent.source_enabled[hole.data.id] = act == 3 and not _state.get_progress(3).vole_caught
	if act != 3:
		hunt.reset(_state.get_progress(3).vole_caught)
		_pounce_left = 0
		world.player.visual.scale = Vector2.ONE
		world.player.visual.position = Vector2.ZERO
	_update_ui()

func _record(id: String) -> bool:
	return false if _state.has_event(id) else _state.log_event(id, _data.act.text.events[id])

func _save() -> void:
	_pending_save = not _saves.save_game()
	_retry_left = _tuning.save_retry_seconds

func moving_input() -> bool:
	# Read the existing movement sources; do not capture or change their fingers.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down").length_squared() > 0.001 or world.player.joystick.direction.length_squared() > 0.001

func sniff() -> bool:
	if _state.get_act() < 3 or ui.sequence.active or not ui.scent.activate():
		return false
	_detect_scent()
	print("HUI_SCENT activated act=", _state.get_act())
	return true

func _detect_scent() -> void:
	if _state.get_act() == 3 and ui.scent.active and ui.scent.source_visible(hole.data.id) and _record("smelled_vole"):
		_save()

func interact() -> bool:
	if _state.get_act() != 3 or not _focused or choice_panel.active or _state.get_progress(3).vole_caught:
		return false
	if not _state.has_event("smelled_vole") or _interaction.nearest(world.player.position) != hole:
		return false
	if hunt.phase == VoleHunt.Phase.IDLE:
		var began := hunt.begin(moving_input())
		_update_ui()
		return began
	if _state.snapshot().food_count >= 2147483647 or not hunt.pounce(moving_input()):
		return false
	var before: Dictionary = _state.snapshot()
	_state.set_value("food_count", before.food_count + 1)
	_state.set_value("satiety", minf(100, before.satiety + _tuning[_data.act.hunt.satiety_key]))
	_state.update_progress("vole_caught", true, 3)
	_record("caught_vole")
	hole.remaining = 0
	ui.scent.source_enabled[hole.data.id] = false
	_pounce_left = _tuning.pounce_seconds
	_feedback = _data.act.text.caught_hint
	_feedback_left = _tuning.continuation_seconds
	_save()
	_update_ui()
	print("HUI_VOLE caught food_count=", _state.snapshot().food_count)
	return true

func choose(id: String) -> bool:
	if _state.get_act() != 3 or not choice_panel.active or _state.get_progress(3).hare_choice_done:
		return false
	return _apply_choice(id)

func _apply_choice(id: String) -> bool:
	if _state.get_act() != 3 or _state.get_progress(3).hare_choice_done or world.player.position.distance_to(hare.position) > _tuning.hare_trigger_radius:
		return false
	var option: Dictionary = {}
	for item in _data.act.choices:
		if item.id == id:
			option = item
	if option.is_empty():
		return false
	var all: Dictionary = _state.snapshot().act_progress
	all["3"].hare_choice_done = true
	all["3"].hare_choice = id
	all["3"].hare_dialogue_done = id == "skip"
	_state.set_value("act_progress", all)
	_state.set_value("talked_to_hare", option.talked_to_hare)
	if option.has("event_id"):
		_record(option.event_id)
	choice_panel.close_silent()
	_save()
	if option.has("dialogue_id"):
		_show_warning()
	print("HUI_HARE choice=", id, " saved=", not _pending_save)
	_update_ui()
	return true

func _show_warning() -> void:
	ui.bubble.speak(_data.dialogue[_data.act.dialogue_id], hare)
	ui.bubble.anchor_offset = Vector2(_tuning.dialogue_offset_x, _tuning.dialogue_offset_y)

func _dialogue_finished() -> void:
	if _state.get_act() == 3 and _state.get_progress(3).hare_choice == "listen" and not _state.get_progress(3).hare_dialogue_done:
		_state.update_progress("hare_dialogue_done", true, 3)
		_save()

func _update_ui() -> void:
	if _state.get_act() < 3:
		return
	ui._hint.position.y = world.get_node("HUD/SprintButton").center.y + _tuning.hint_offset_y
	ui.sniff_button.show()
	ui.sniff_button.available = not ui.scent.active and ui.scent.cooldown <= 0
	ui.sniff_button.cooldown_fraction = ui.scent.cooldown / maxf(0.001, world.tuning.scent.cooldown_seconds)
	ui.sniff_button.breathing = false
	ui.sniff_button.queue_redraw()
	ui.interact_button.visible = _state.get_act() == 3 and not _state.get_progress(3).vole_caught and not choice_panel.active and _state.has_event("smelled_vole") and _interaction.nearest(world.player.position) == hole
	ui.interact_button.caption = _data.act.text.pounce_prompt if hunt.phase == VoleHunt.Phase.WINDOW else _data.act.text.wait_prompt
	ui.interact_button.available = hunt.phase in [VoleHunt.Phase.IDLE, VoleHunt.Phase.WINDOW]
	ui.interact_button.queue_redraw()
	ui._hint.visible = hunt.phase == VoleHunt.Phase.WAITING or _feedback_left > 0
	ui._hint.text = _data.act.text.waiting_hint if hunt.phase == VoleHunt.Phase.WAITING else _feedback
	ui._continuation.visible = _hint_left > 0 and not (is_instance_valid(world.discovery_note) and world.discovery_note.visible)
	ui._continuation.text = _data.act.text.entry_hint if _state.get_act() == 3 else _data.act.text.continuation
	ui._continuation.modulate.a = minf(1, _hint_left)

func _process(delta: float) -> void:
	if not is_instance_valid(world) or _data.is_empty() or not _focused:
		return
	if _state.get_act() < 3:
		return
	_hint_left = maxf(0, _hint_left - delta)
	_feedback_left = maxf(0, _feedback_left - delta)
	if _state.get_act() != 3:
		_update_ui()
		return
	var progress: Dictionary = _state.get_progress(3)
	var near_hare: bool = world.player.position.distance_to(hare.position) <= _tuning.hare_trigger_radius
	if near_hare:
		if _record("met_hare"):
			_save()
		if not progress.hare_choice_done and not choice_panel.active:
			choice_panel.open()
	elif choice_panel.active:
		choice_panel.close_silent()
	_detect_scent()
	if hunt.tick(delta, moving_input()):
		_feedback = _data.act.text.miss_hint
		_feedback_left = _tuning.continuation_seconds
	hole.head_visible = hunt.phase == VoleHunt.Phase.WINDOW
	hole.queue_redraw()
	world.player.visual.scale.y = _tuning.crouch_scale_y if hunt.phase in [VoleHunt.Phase.WAITING, VoleHunt.Phase.WINDOW] else 1.0
	_pounce_left = maxf(0, _pounce_left - delta)
	world.player.visual.position.y = -sin(PI * _pounce_left / _tuning.pounce_seconds) * _tuning.pounce_height
	if _pending_save:
		_retry_left -= delta
		if _retry_left <= 0:
			_save()
	var center := Vector2(_data.act.region_center[0], _data.act.region_center[1])
	if progress.vole_caught and world.player.position.distance_to(center) > _tuning.exit_radius:
		_outside_left += delta
	else:
		_outside_left = 0
	var dialogue_done: bool = progress.hare_choice != "listen" or progress.hare_dialogue_done
	if progress.vole_caught and dialogue_done and not _pending_save and _pounce_left <= 0 and (progress.hare_choice_done or _outside_left >= _tuning.exit_hold_seconds):
		_record("act3_done")
		_state.change_act(int(_data.act.next_act))
		print("HUI_ACT3 complete choice=", progress.hare_choice)
	_update_ui()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_focused = false
		if is_instance_valid(_state):
			hunt.reset(_state.get_progress(3).vole_caught)
		if is_instance_valid(hole):
			hole.head_visible = false
			hole.queue_redraw()
		if is_instance_valid(world):
			world.player.visual.scale = Vector2.ONE
			world.player.visual.position = Vector2.ZERO
		_pounce_left = 0
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_focused = true
