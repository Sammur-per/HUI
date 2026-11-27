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
var _last_notice := ""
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
	set_process(true)
	print("HUI_GENERATED_READY source=",session.spec.provenance.source," entities=",session.spec.entities.size())

func _add_entity(entity: Dictionary) -> void:
	var visual: Node2D
	match entity.type:
		"mother":
			visual = ScriptedMother.new()
			visual.configure(76.0)
		"squirrel":
			visual = SquirrelVisual.new()
			visual.configure({"squirrel_height":48.0,"dig_cycle_seconds":3.2,"soil_particles":5,"rustle_leaves_per_patch":0,"rustle_amplitude":1.0},Vector2.ZERO,[])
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
	label.position = Vector2(-70,-112)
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
	var paper := UIKit.card(Color(UITheme.color("paper_light"),0.92))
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
	if _visuals[target] is BerryBush:
		_visuals[target].set_remaining(maxi(0,3-session.count_for(target,action)))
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
