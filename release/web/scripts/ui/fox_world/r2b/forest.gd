extends "res://scripts/ui/fox_world/r2a/forest.gd"
const RESIDENT:=preload("res://scripts/ui/fox_world/r2b/contracts.gd")
var squirrel:=SquirrelBehaviorSystem.new()
var resident_ready:=false
var checkpoint_seconds:=0.

func _session_contracts() -> B2ExplorationContracts:
	return RESIDENT.new()

func _build_descriptors() -> void:
	super._build_descriptors()
	if not squirrel.prepare(manager._pack):
		push_error("R2B squirrel registered poses unavailable")
		return
	squirrel.position=RESIDENT.HOME
	actors.add_child(squirrel)
	sprites[RESIDENT.ID]=squirrel.picture
	roots[RESIDENT.ID]=squirrel
	descriptors[RESIDENT.ID]={"position":squirrel.position,"region_id":"creek","asset_id":"hui.m4b.animation.squirrel.v1","name":"松鼠","actions":["observe"],"senses":["hearing"],"enabled":true}

func _ready() -> void:
	await super._ready()
	if not play_ready or squirrel.get_parent()==null:
		play_ready=false
		if is_instance_valid(player):player.set_physics_process(false)
		if squirrel.get_parent()==null:squirrel.free()
		return
	var persisted:=exploration.snapshot()
	squirrel.restore_resident(persisted.animal_states,persisted.world_time.elapsed_seconds,persisted.world_seed)
	descriptors[RESIDENT.ID].position=squirrel.position
	squirrel.transitioned.connect(_on_behavior)
	resident_ready=true
	_checkpoint()

func _on_behavior(_previous:String,current:String) -> void:
	if current=="flee" and squirrel.visible_fox:
		exploration.note_witnessed_once(RESIDENT.ID,"目击松鼠退避")

func _physics_process(delta:float) -> void:
	super._physics_process(delta)
	if not resident_ready or paused_world or knowledge_open or _closing:return
	squirrel.advance(delta,exploration.elapsed_world_seconds(),player,gesture.active)
	descriptors[RESIDENT.ID].position=squirrel.position
	checkpoint_seconds+=delta
	if checkpoint_seconds>=1.:
		checkpoint_seconds=0.
		_checkpoint()

func _checkpoint() -> void:
	if resident_ready:
		exploration.update_animal(RESIDENT.ID,RESIDENT.PROFILE,squirrel.state,squirrel.position,squirrel.elapsed)

func save_now() -> bool:
	_checkpoint()
	return super.save_now()

func _start_autosave() -> void:
	_checkpoint()
	super._start_autosave()

func target_name(id:String) -> String:
	return "松鼠" if id==RESIDENT.ID else super.target_name(id)
