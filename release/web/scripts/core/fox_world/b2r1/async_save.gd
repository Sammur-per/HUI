class_name B2AsyncSave
extends RefCounted
## Owns a detached state/contracts copy; never touches live nodes or live session.
var thread:=Thread.new()
var revision:=-1
var position:=Vector2.ZERO
var started_usec:=0
func start(session:B2ExplorationSession,slot:String,folder:String)->Error:
	if thread.is_started():return ERR_BUSY
	var state:=session.snapshot()
	var contracts:=session.contracts.detached_copy() as B2ExplorationContracts
	revision=session.revision;position=Vector2(state.fox_position[0],state.fox_position[1]);started_usec=Time.get_ticks_usec()
	return thread.start(_write.bind(contracts,state,slot,folder))
func _write(contracts:B2ExplorationContracts,state:Dictionary,slot:String,folder:String)->Dictionary:
	var detached:=B2ExplorationSession.new(contracts)
	if not detached.restore(state):return {"ok":false,"status":"invalid_detached_snapshot","read_only":false}
	var store:=B2SaveStore.new(detached,slot,folder)
	var ok:=store.save()
	var result:=store.last_result.duplicate(true)
	result.ok=ok;result.read_only=store.read_only;result.worker_ms=(Time.get_ticks_usec()-started_usec)/1000.0
	return result
func running()->bool:return thread.is_started() and thread.is_alive()
func finish()->Dictionary:
	if not thread.is_started():return {}
	return thread.wait_to_finish()
