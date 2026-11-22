extends Node

const Data = preload("res://scripts/core/world_data.gd")
var _lighting := CanvasModulate.new()
var _tints: Array[Color] = []
var _duration: float
var _transition: Tween

func _ready() -> void:
	var tuning := Data.read_json("res://data/tuning.json")
	if not Data.validate_tuning(tuning):
		push_error("M2 invalid time tuning")
		get_tree().quit(1)
		return
	_duration = tuning.time.transition_seconds
	for tint in tuning.time.tints:
		_tints.append(Color(tint))
	add_child(_lighting)
	WorldState.act_changed.connect(_change_act)
	WorldState.state_replaced.connect(_restore)
	_restore()

func _restore() -> void:
	if is_instance_valid(_transition):
		_transition.kill()
	_lighting.color = _tints[WorldState.get_act() - 1]

func _change_act(act: int) -> void:
	if is_instance_valid(_transition):
		_transition.kill()
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition.tween_property(_lighting, "color", _tints[act - 1], _duration)
	print("HUI_ACT act=", act, " time=", WorldState.get_time_of_day())
