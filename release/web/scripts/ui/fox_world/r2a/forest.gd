extends "res://scripts/ui/fox_world/visual_r1/d_polish.gd"
func _fox_actor_script() -> Script:
	return preload("res://scripts/ui/fox_world/r2a/fox.gd")

func _ready() -> void:
	await super._ready()
	if play_ready and not player.enable_motion(self):
		play_ready=false
		player.set_physics_process(false)
		push_error("R2-A fox motion scope or registered frame layers failed")

func _physics_process(delta:float) -> void:
	super._physics_process(delta)
	if not play_ready:return
	player.sensing=("sniff" if mode=="scent" else "listen") if gesture.active else ""
	player.running_requested=overlay.joystick.finger>=0 and overlay.joystick.direction.length()>.92

func perform_action(verb:String) -> Dictionary:
	var result:=super.perform_action(verb)
	if result.ok:
		if verb in ["observe","listen","sniff"]:player.respond(verb)
		elif verb=="touch_water":player.respond("interact")
	return result

func _process(delta:float) -> void:
	super._process(delta)
	if play_ready:player.sprite.speed_scale=0. if paused_world or knowledge_open else 1.
