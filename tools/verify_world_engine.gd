extends SceneTree
var assertions := 0
var failures: Array[String] = []
func _initialize() -> void:call_deferred("_run")
func check(value: bool,label: String) -> void:
	assertions+=1
	if not value:failures.append(label);push_error(label)
func _run() -> void:
	var spec: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_fox.json"))
	check(WorldSpec.validate(spec).ok,"Valid offline WorldSpec")
	var bad: Dictionary=spec.duplicate(true)
	bad.assets.player="res://scripts/unknown.gd"
	check(not WorldSpec.validate(bad).ok,"Reject arbitrary asset paths")
	bad=spec.duplicate(true);bad.schema_version=2
	check(not WorldSpec.validate(bad).ok,"Reject future version")
	bad=spec.duplicate(true);bad.entities[0].actions.append("execute_script")
	check(not WorldSpec.validate(bad).ok,"Reject executable actions")
	bad=spec.duplicate(true);bad.regions[0].links=[]
	check(not WorldSpec.validate(bad).ok,"Reject disconnected map")
	bad=spec.duplicate(true);bad.objectives[0].count=3
	check(not WorldSpec.validate(bad).ok,"Reject impossible objective counts")
	bad=spec.duplicate(true);bad.category="object"
	check(not WorldSpec.validate(bad).ok,"Reject unsupported reskin")
	bad=spec.duplicate(true);bad.resources.energy=NAN
	check(not WorldSpec.validate(bad).ok,"Reject nonfinite state")
	var generator:=HUIWorldGenerator.new()
	root.add_child(generator)
	var local:=generator.offline_example()
	check(local.ok and local.spec.provenance.source=="offline_example","Offline source remains explicit")
	generator.queue_free()
	print("WORLD_ENGINE_TEST %s assertions=%d"%["PASS" if failures.is_empty() else "FAIL",assertions])
	quit(0 if failures.is_empty() else 1)
