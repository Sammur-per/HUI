extends "res://scripts/core/forest_world.gd"
signal journey_finished
var session: HUIWorldSession
var _status: Label
var _hint: Label
var _actions: VBoxContainer
var _nearest := ""
var _elapsed := 0.0
var _autosave := 0.0
var _fires: Dictionary = {}
var _hud_paper: PanelContainer
var _event_paper: PanelContainer
var _dynamic: HUIDynamicExperience
var _listen_button: Button
var _world_tint: CanvasModulate
var _wind_leaves: Array[Sprite2D] = []
var _choice_pause_until := 0.0
var _visuals: Dictionary = {}
const ACTION_NAMES := {"forage":"采集", "observe":"观察", "share":"分享食物", "rest":"休憩"}

static func create(value: HUIWorldSession) -> Node2D:
	var forest: Node2D = preload("res://scenes/main.tscn").instantiate()
	forest.set_script(load("res://scripts/ai/generated_forest.gd"))
	forest.session = value
	# This legacy director allocates its lighting before _ready; it is not yet owned by the tree.
	forest.get_node("TimeDirector")._lighting.free()
	for path in ["TimeDirector","HUD/DeveloperControls"]:
		forest.get_node(path).free()
	return forest

func _ready() -> void:
	tuning = Data.read_json("res://data/tuning.json")
	map_data = Data.read_json("res://data/maps/autumn_forest.json")
	map_size = Vector2(map_data.size[0],map_data.size[1])
	$Ground.map_size = map_size
	$Ground.seed_value = int(session.spec.environment.seed)
	$Ground.queue_redraw()
	for item in map_data.obstacles:_add_obstacle(item)
	_add_boundaries()
	_configure_keyboard()
	player = $Actors/Player
	player.record_to_world_state = false
	player.configure(tuning)
	player.position = session.position
	$HUD/VirtualJoystick.configure(tuning.joystick)
	$HUD/SprintButton.configure(tuning.sprint)
	player.joystick = $HUD/VirtualJoystick
	player.sprint_button = $HUD/SprintButton
	player.joystick.session_ended.connect(player.interrupt_input)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	$Actors/Player/Camera2D.reset_smoothing()
	text_sequence = null
	for entity in session.spec.entities:_add_entity(entity)
	_build_hud()
	_refresh_status()
	_build_environment()
	_dynamic = HUIDynamicExperience.new()
	_dynamic.session = session
	_dynamic.event_ready.connect(_present_event)
	_dynamic.status_changed.connect(func(message: String) -> void:_hint.text = message)
	add_child(_dynamic)
	if not session.pending_event().is_empty():_present_event(session.pending_event())
	set_process(true)
	print("HUI_GENERATED_READY source=",session.spec.provenance.source," entities=",session.spec.entities.size())

func _add_entity(entity: Dictionary) -> void:
	var visual: Node2D
	match entity.type:
		"mother":
			visual = ScriptedMother.new()
			visual.configure(130.0)
		"squirrel":
			visual = SquirrelVisual.new()
			visual.configure({"squirrel_height":72.0,"dig_cycle_seconds":3.2,"soil_particles":5,"rustle_leaves_per_patch":0,"rustle_amplitude":1.0},Vector2.ZERO,[])
		"berry":
			visual = BerryBush.new()
			visual.configure({"position":[0,0]})
	visual.position = session.entity_position(entity)
	$Actors.add_child(visual)
	_visuals[entity.id] = visual
	var label := Label.new()
	label.text = entity.name
	label.add_theme_font_override("font",UITheme.title_font())
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("#415346"))
	label.position = Vector2(-70,-150 if entity.type == "mother" else -100 if entity.type == "squirrel" else -80)
	label.size.x = 140
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visual.add_child(label)

func _build_hud() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2.ZERO
	box.custom_minimum_size = Vector2(420,0)
	box.add_theme_constant_override("separation",8)
	var title := UIKit.label(session.spec.name,26,true)
	box.add_child(title)
	box.add_child(UIKit.label("DeepSeek 世界" if session.spec.provenance.source == "ai" else "离线示例 · 非实时生成",14,false,true))
	_status = UIKit.label("",18,false)
	box.add_child(_status)
	_hint = UIKit.wrap_label(session.spec.identity.wish,17,UITheme.color("ink"))
	box.add_child(_hint)
	_listen_button = UIKit.button("听听此刻",UIKit.Variant.SECONDARY,func() -> void:_dynamic.request_next())
	_listen_button.visible = session.spec.provenance.source == "ai"
	box.add_child(_listen_button)
	var paper := UIKit.card(Color(UITheme.color("paper_light"),0.92))
	_hud_paper = paper
	paper.position = Vector2(get_viewport_rect().size.x - 458,84)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,14)
	margin.add_child(box)
	paper.add_child(margin)
	get_viewport().size_changed.connect(func() -> void:paper.position = Vector2(get_viewport_rect().size.x - 458,84))
	$HUD.add_child(paper)
	_actions = VBoxContainer.new()
	_actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_actions.position = Vector2(get_viewport_rect().size.x*0.5-120,get_viewport_rect().size.y-240)
	_actions.custom_minimum_size = Vector2(240,0)
	_actions.add_theme_constant_override("separation",8)
	$HUD.add_child(_actions)
	get_viewport().size_changed.connect(func() -> void:_actions.position = Vector2(get_viewport_rect().size.x*0.5-120,get_viewport_rect().size.y-240))

func _process(delta: float) -> void:
	if not is_instance_valid(player):return
	session.position = player.position
	session.advance(delta)
	player.set_physics_process(session.elapsed_seconds >= _choice_pause_until)
	_update_environment(delta)
	_dynamic.tick()
	_listen_button.disabled = _dynamic.busy or session.ai_attempts >= 3 or session.elapsed_seconds < 12 or session.elapsed_seconds-session.last_ai_at < 30 or session.goals_done() or not session.pending_event().is_empty()
	_elapsed += delta
	_autosave += delta
	if _autosave >= 20.0:
		_autosave = 0.0
		if not WorldEngine.save_session(session):_hint.text = "自动保存未完成，请暂停后重试保存。"
	for event in session.spec.events:
		if event.trigger != "interval":continue
		var fired := int(_fires.get(event.id,0))
		if fired < int(event.max_fires) and _elapsed >= float(event.cooldown) * (fired + 1):
			_fires[event.id] = fired+1
			_hint.text = event.message
	var nearest := ""
	var distance := 100.0
	for entity in session.spec.entities:
		var d := player.position.distance_to(session.entity_position(entity))
		if d < distance:distance = d;nearest = entity.id
	if nearest != _nearest:
		_nearest = nearest
		_refresh_actions()

func _refresh_status() -> void:
	if not is_instance_valid(_status):return
	var lines: Array[String] = ["精力 %d · 食物 %d" % [session.resources.energy,session.resources.food]]
	for goal in session.spec.objectives:
		lines.append(("✓ " if session.count_for(goal.target,goal.action) >= int(goal.count) else "○ ") + goal.label)
	_status.text = "\n".join(lines)
	_refresh_actions()

func _refresh_actions() -> void:
	for child in _actions.get_children():
		_actions.remove_child(child);child.queue_free()
	for entity in session.spec.entities:
		if entity.id != _nearest:continue
		for action in entity.actions:
			var target: String = entity.id
			var chosen: String = action
			var button := UIKit.button(ACTION_NAMES[action] + " · " + entity.name,UIKit.Variant.SECONDARY,func() -> void:perform(target,chosen))
			button.clip_text = true
			button.tooltip_text = entity.name
			_actions.add_child(button)
		if entity.id == session.spec["return"].entity and session.goals_done():
			_actions.add_child(UIKit.button("此心有归 · 洄归",UIKit.Variant.PRIMARY,_finish))

func perform(target: String, action: String) -> bool:
	session.position = player.position
	if not session.apply_action(target,action):
		_hint.text = "请走近一些；此刻的食物或互动次数也可能不足。"
		return false
	_hint.text = ACTION_NAMES[action] + "完成。" + ("目标已达成，可以回到母亲身边洄归。" if session.goals_done() else "")
	for event in session.spec.events:
		if event.trigger == "after_action" and not _fires.has(event.id):
			_fires[event.id] = 1;_hint.text = event.message
	_update_berry_visuals()
	_refresh_status()
	if not WorldEngine.save_session(session):_hint.text = "互动已完成，但保存失败。请暂停后重试。"
	return true

func save_journey() -> bool:
	session.position = player.position
	return WorldEngine.save_session(session)

func _finish() -> void:
	if player.position.distance_to(session.entity_position(_return_entity())) > 100.0:return
	if WorldEngine.finish(session):journey_finished.emit()
	else:_hint.text = "手记或旅程尚未保存，请重试。"

func _return_entity() -> Dictionary:
	for entity in session.spec.entities:
		if entity.id == session.spec["return"].entity:return entity
	return {}

func _present_event(event: Dictionary) -> void:
	if is_instance_valid(_event_paper):_event_paper.queue_free()
	_hud_paper.hide()
	_event_paper = UIKit.card(UITheme.color("paper_light"))
	_event_paper.position = Vector2(get_viewport_rect().size.x-458,84)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,14)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 420
	column.add_theme_constant_override("separation",10)
	column.add_child(UIKit.label(event.title,26,true))
	column.add_child(UIKit.label("林间回应 · DeepSeek" if event.provenance.source == "ai" else "林间片刻 · 本地规则",14,false,true))
	var reading := ScrollContainer.new()
	reading.custom_minimum_size = Vector2(420,clampf(ceilf(event.message.length()/22.0)*25.0,50.0,112.0))
	reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var words := UIKit.wrap_label(event.message,18,UITheme.color("ink"))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reading.add_child(words)
	column.add_child(reading)
	for choice in event.choices:
		var selected: String = choice.id
		var button := UIKit.button(choice.label,UIKit.Variant.SECONDARY,func() -> void:_choose_event(event.id,selected))
		button.clip_text = true
		button.tooltip_text = choice.label
		column.add_child(button)
	column.add_child(UIKit.button("收起纸页",UIKit.Variant.TEXT,func() -> void:_choose_event(event.id,"__dismissed")))
	margin.add_child(column)
	_event_paper.add_child(margin)
	$HUD.add_child(_event_paper)
	get_viewport().size_changed.connect(func() -> void:
		if is_instance_valid(_event_paper):_event_paper.position = Vector2(get_viewport_rect().size.x-458,84),CONNECT_ONE_SHOT)

func _choose_event(event_id: String, choice: String) -> void:
	if not session.choose_event(event_id,choice):return
	if choice in ["listen","rest","watch"]:
		player.interrupt_input()
		player.velocity = Vector2.ZERO
		player.visual.animate(player.facing,0.0,0.0)
		_choice_pause_until = session.elapsed_seconds + (1.6 if choice == "rest" else 0.8)
		player.set_physics_process(false)
	if is_instance_valid(_event_paper):_event_paper.hide()
	_hud_paper.show()
	_hint.text = "这片刻也已留在旅途中。" if choice != "__dismissed" else session.spec.identity.wish
	_refresh_status()
	if not WorldEngine.save_session(session):_hint.text = "选择已记录，但保存失败，请暂停后重试。"

func _build_environment() -> void:
	_world_tint = CanvasModulate.new()
	add_child(_world_tint)
	_world_tint.color = Color("#F3DDC4") if _environment().light == "dusk" else Color.WHITE
	var texture: Texture2D = load("res://assets/ui/prologue/leaf.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(session.spec.environment.seed)+61
	for index in 12:
		var leaf := Sprite2D.new()
		leaf.texture = texture
		leaf.scale = Vector2.ONE*18.0/texture.get_height()
		leaf.position = Vector2(rng.randf_range(50,map_size.x-50),rng.randf_range(50,map_size.y-50))
		leaf.set_meta("origin",leaf.position)
		leaf.modulate.a = 0.0
		add_child(leaf)
		_wind_leaves.append(leaf)
	_update_berry_visuals()

func _environment() -> Dictionary:
	var state := {"weather":"breeze" if session.elapsed_seconds >= 45 else "still","light":"dusk" if session.elapsed_seconds >= 180 else "day"}
	for record in session.event_history:
		state = record.event.environment.duplicate()
	if session.elapsed_seconds >= 180:state.light = "dusk"
	return state

func _update_environment(delta: float) -> void:
	var state := _environment()
	var tint := Color("#F3DDC4") if state.light == "dusk" else Color.WHITE
	_world_tint.color = _world_tint.color.lerp(tint,minf(1.0,delta*0.35))
	for index in _wind_leaves.size():
		var leaf := _wind_leaves[index]
		var origin: Vector2 = leaf.get_meta("origin")
		leaf.modulate.a = move_toward(leaf.modulate.a,0.22 if state.weather == "breeze" else 0.0,delta*0.15)
		leaf.position = Vector2(fposmod(origin.x + session.elapsed_seconds*13.0,map_size.x),origin.y+sin(session.elapsed_seconds*0.8+index)*4.0)
		leaf.rotation = sin(session.elapsed_seconds*0.4+index)*0.3
	var behavior := {}
	for record in session.event_history:
		behavior[record.event.npc.entity] = record.event.npc.behavior
	for entity in session.spec.entities:
		var visual: Node2D = _visuals[entity.id]
		var close := player.position.distance_to(visual.position) <= 150.0
		if visual is ScriptedMother:
			visual.pose(player.position-visual.position if (close or behavior.has(entity.id)) and behavior.get(entity.id,"watch") == "watch" else Vector2.DOWN,false,delta)
		elif visual is SquirrelVisual:
			visual.mode = "idle" if behavior.get(entity.id,"") == "listen" or close else "dig"

func _update_berry_visuals() -> void:
	for entity in session.spec.entities:
		if not _visuals[entity.id] is BerryBush:continue
		var remaining := 0
		for rule in session.spec.rules:
			if rule.target == entity.id and rule.action == "forage":remaining += int(rule.max_uses)-session.count_for(entity.id,"forage")
		_visuals[entity.id].set_remaining(mini(3,maxi(0,remaining)))
