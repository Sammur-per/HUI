extends "res://scripts/ui/fox_world/visual_r1/forest.gd"
const QUIET_BOUGH := preload("res://scripts/ui/fox_world/visual_r1/quiet_bough.gd")
var polished := false
var resting_offset := Vector2.ZERO

func _ready() -> void:
	await super._ready()
	if not ready_visual:return
	resting_offset=camera.offset
	set_polished(true)

func set_polished(enabled:bool) -> void:
	if polished==enabled:return
	polished=enabled
	for i in branches.size():
		var previous=branches[i]
		var replacement=QUIET_BOUGH.new() if enabled else BOUGH.new()
		replacement.reach=previous.reach
		replacement.width=previous.width
		replacement.seed_value=previous.seed_value
		replacement.position=previous.position
		replacement.modulate=previous.modulate
		replacement.z_index=previous.z_index
		replacement.set_meta("origin",previous.get_meta("origin"))
		branches[i]=replacement
		remove_child(previous)
		previous.free()
		add_child(replacement)
	update_framing()

func update_framing() -> void:
	var distance:=player.global_position.distance_to(sprites[ANCIENT].global_position)
	var approach:=1.-smoothstep(100.,520.,distance)
	camera.offset=resting_offset+Vector2.UP*44.*approach if polished else resting_offset

func _process(delta:float) -> void:
	if polished:update_framing()
	super._process(delta)
