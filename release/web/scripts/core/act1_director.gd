extends Node

const Chapter = preload("res://scripts/core/act1_data.gd")
const Nest = preload("res://scripts/core/nest_visual.gd")
var world: Node2D
var scent: ScentView
var mother: ScriptedMother
var berry: BerryBush
var sequence: TextSequence
var bubble: DialogueBubble
var sniff_button: TouchAction
var interact_button: TouchAction
var _state: Node
var _saves: Node
var _data: Dictionary
var _tuning: Dictionary
var _interaction := InteractionController.new()
var _hint: Label
var _continuation: Label
var _departing := false
var _elapsed := 0.0
var _debounce := 0.0
var _continuation_left := 0.0
var _feedback_left := 0.0

func configure(forest: Node2D, tuning: Dictionary) -> void:
	world = forest
	_tuning = tuning
	_data = Chapter.load_all()
	_state = get_node("/root/WorldState")
	_saves = get_node("/root/SaveService")
	var nest := Nest.new()
	nest.position = Vector2(world.map_data.spawn[0], world.map_data.spawn[1])
	world.add_child(nest)
	world.move_child(nest, 1)
	mother = ScriptedMother.new()
	mother.configure(tuning.act1.mother_height)
	world.get_node("Actors").add_child(mother)
	berry = BerryBush.new()
	berry.configure(_data.interactables.objects[0])
	world.get_node("Actors").add_child(berry)
	_interaction.objects.append(berry)
	scent = ScentView.new()
	scent.configure(tuning.scent, _data.scents.sources, world.player)
	world.get_node("ScentLayer").add_child(scent)
	var hud := world.get_node("HUD")
	sniff_button = TouchAction.new()
	sniff_button.round_button = true
	sniff_button.caption = "嗅"
	sniff_button.activated.connect(sniff)
	hud.add_child(sniff_button)
	interact_button = TouchAction.new()
	interact_button.caption = berry.data.prompt
	interact_button.activated.connect(interact)
	hud.add_child(interact_button)
	_hint = ChapterStyle.label(19, Color("#65745d"))
	hud.add_child(_hint)
	_continuation = ChapterStyle.label(23)
	_continuation.text = _data.act.text.continuation
	hud.add_child(_continuation)
	bubble = DialogueBubble.new()
	bubble.configure(tuning.text)
	bubble.finished.connect(_dialogue_finished)
	hud.add_child(bubble)
	sequence = TextSequence.new()
	hud.add_child(sequence)
	sequence.configure(tuning.text, _data.act.text)
	sequence.advanced.connect(_intro_advanced)
	sequence.finished.connect(_intro_finished)
	get_viewport().size_changed.connect(_layout)
	_state.state_replaced.connect(_restore)
	_state.act_changed.connect(_act_changed)
	_layout()
	_restore()

func _layout() -> void:
	var settings: Dictionary = _tuning.act1_ui
	var anchor: Vector2 = world.get_node("HUD/SprintButton").center
	sniff_button.size = Vector2.ONE * settings.sniff_size
	sniff_button.position = anchor + Vector2(settings.sniff_offset_x, settings.sniff_offset_y) - sniff_button.size / 2
	interact_button.size = Vector2(settings.interact_width, settings.interact_height)
	interact_button.position = anchor + Vector2(settings.interact_offset_x, settings.interact_offset_y) - interact_button.size / 2
	_hint.size = Vector2(450, 44)
	_hint.position = Vector2(get_viewport().get_visible_rect().size.x / 2 - 225, anchor.y + settings.hint_offset_y)
	_continuation.size = Vector2(400, 52)
	_continuation.position = Vector2(get_viewport().get_visible_rect().size.x / 2 - 200, 92)

func _world_input(enabled: bool) -> void:
	world.player.set_physics_process(enabled)
	var joystick: HuiJoystick = world.get_node("HUD/VirtualJoystick")
	var sprint: SprintButton = world.get_node("HUD/SprintButton")
	joystick.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	sprint.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	joystick.visible = enabled
	sprint.visible = enabled
	joystick._reset()
	world.player.interrupt_input()

func _restore() -> void:
	scent.reset()
	bubble.active = false
	bubble.hide()
	sequence.active = false
	sequence.hide()
	sniff_button.clear_touch()
	interact_button.clear_touch()
	_elapsed = 0
	_debounce = 0
	_feedback_left = 0
	var progress: Dictionary = _state.get_progress()
	berry.set_remaining(progress.berries_remaining)
	mother.position = Chapter.path_point(_data.act.mother_path, progress.mother_route_distance)
	mother.modulate.a = 1
	_departing = _state.has_event("mother_left")
	if _state.get_act() == 1 and not _state.has_event("prologue_done"):
		_world_input(false)
		sequence.play(_data.intro.lines, progress.intro_index)
	else:
		_world_input(true)
		if _state.get_act() == 1 and _state.has_event("met_mother") and not _departing:
			_show_dialogue()
	_act_changed(_state.get_act())
	_update_ui()

func _intro_advanced(index: int) -> void:
	_state.update_progress("intro_index", index)
	_saves.save_game()

func _intro_finished() -> void:
	var wishes := PackedStringArray()
	for line in _data.intro.lines:
		if line.is_wish:
			wishes.append(line.text)
	_state.set_value("wish", "\n".join(wishes))
	_state.update_progress("intro_index", _data.intro.lines.size())
	_record("prologue_done")
	_saves.save_game()
	_world_input(true)
	_elapsed = 0
	_update_ui()

func _record(id: String) -> bool:
	if _state.has_event(id):
		return false
	return _state.log_event(id, _data.act.text.events[id])

func _show_dialogue() -> void:
	_record("met_mother")
	bubble.speak(_data.dialogue[_data.act.dialogue_id], mother)
	_saves.save_game()

func _dialogue_finished() -> void:
	if _state.get_act() == 1:
		_departing = true

func sniff() -> bool:
	if _state.get_act() >= 3 and is_instance_valid(world.act3):
		return world.act3.sniff()
	if _state.get_act() == 2 and is_instance_valid(world.act2):
		return world.act2.sniff()
	if sequence.active or not _state.has_event("mother_left") or not scent.activate():
		return false
	if berry.remaining > 0 and _record("smelled_berry"):
		_saves.save_game()
	_update_ui()
	print("HUI_SCENT activated particles=", _tuning.scent.max_particles)
	return true

func interact() -> bool:
	if _state.get_act() >= 3 and is_instance_valid(world.act3):
		return world.act3.interact()
	if sequence.active or _debounce > 0:
		return false
	var object := _interaction.nearest(world.player.position)
	if object == null:
		return false
	if object.data.type == "acorn":
		return world.act2.open_choice()
	if not _state.has_event("smelled_berry"):
		return false
	var first: bool = not _state.has_event("ate_first_berry")
	var before: Dictionary = _state.snapshot()
	_state.update_progress("berries_remaining", object.remaining - 1)
	_state.set_value("satiety", minf(100, before.satiety + _tuning.act1.berry_satiety_gain))
	_state.log_event(object.data.first_result_event_id if first else object.data.result_event_id, _data.act.text.events[object.data.first_result_event_id if first else object.data.result_event_id])
	object.set_remaining(object.remaining - 1)
	_debounce = _tuning.act1.interaction_debounce
	_feedback_left = _tuning.act1.continuation_seconds
	if first and _state.get_act() == 1:
		_record("act1_done")
		_state.change_act(int(_data.act.next_act))
	else:
		_saves.save_game()
	print("HUI_BERRY remaining=", berry.remaining, " satiety=", _state.snapshot().satiety)
	_update_ui()
	return true

func _act_changed(act: int) -> void:
	if act != 1 and sequence.active:
		sequence.active = false
		sequence.hide()
		_world_input(true)
	_continuation_left = _tuning.act1.continuation_seconds if act == 2 else 0
	_update_ui()

func _update_ui() -> void:
	if _state.get_act() >= 2 and is_instance_valid(world.act2):
		return
	var playing := not sequence.active
	sniff_button.visible = playing
	sniff_button.available = playing and _state.has_event("mother_left") and not scent.active and scent.cooldown <= 0
	sniff_button.cooldown_fraction = scent.cooldown / maxf(0.001, _tuning.scent.cooldown_seconds)
	sniff_button.breathing = sniff_button.available and not _state.has_event("smelled_berry") and _elapsed > _tuning.act1.tutorial_delay
	sniff_button.queue_redraw()
	interact_button.visible = playing and _state.has_event("smelled_berry") and _interaction.nearest(world.player.position) != null
	interact_button.available = _debounce <= 0
	interact_button.queue_redraw()
	_hint.visible = playing and (_feedback_left > 0 or (_state.has_event("mother_left") and not _state.has_event("smelled_berry")))
	_hint.text = _data.act.text.ate_feedback if _feedback_left > 0 else _data.act.text.hint
	_continuation.visible = playing and _continuation_left > 0
	_continuation.modulate.a = minf(1, _continuation_left)

func _process(delta: float) -> void:
	if not is_instance_valid(world) or _data.is_empty():
		return
	_update_ui()
	if sequence.active:
		mother.hide()
		return
	_elapsed += delta
	_debounce = maxf(0, _debounce - delta)
	_feedback_left = maxf(0, _feedback_left - delta)
	_continuation_left = maxf(0, _continuation_left - delta)
	var progress: Dictionary = _state.get_progress()
	scent.act = _state.get_act()
	var length := Chapter.path_length(_data.act.mother_path)
	if _state.get_act() == 1 and not _state.has_event("met_mother") and world.player.position.distance_to(mother.position) <= _tuning.act1.mother_trigger_radius:
		_show_dialogue()
	if _departing and progress.mother_route_distance < length:
		var distance := minf(length, progress.mother_route_distance + delta * _tuning.act1.mother_speed)
		var next := Chapter.path_point(_data.act.mother_path, distance)
		mother.pose(next - mother.position, true, delta)
		mother.position = next
		_state.update_progress("mother_route_distance", distance)
		if _record("mother_left"):
			_saves.save_game()
		scent.trace_distances["mother"] = distance
	else:
		scent.trace_distances["mother"] = progress.mother_route_distance
	mother.visible = progress.mother_route_distance < length and (_state.get_act() == 1 or _departing)
	mother.modulate.a = clampf((length - progress.mother_route_distance) / _tuning.act1.mother_fade_distance, 0, 1)
	scent.source_enabled[berry.data.id] = berry.remaining > 0
	scent.source_enabled["mother"] = progress.mother_route_distance > 0

func _input(event: InputEvent) -> void:
	if sequence == null or sequence.active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			sniff()
		elif event.physical_keycode == KEY_E:
			interact()
