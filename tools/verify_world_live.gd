extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var generator := HUIWorldGenerator.new()
	root.add_child(generator)
	var result := await generator.generate("我想成为一只秋日森林中的小狐狸，找到食物，观察松鼠，把食物带回母亲身边。")
	var ok: bool = result.get("ok",false) and result.get("spec",{}).get("provenance",{}).get("source","") == "ai"
	print("ENGINE_LIVE_HTTP ","PASS" if ok else "FAIL", " cached=",result.get("cached",false)," error=",result.get("error","none"))
	generator.queue_free()
	quit(0 if ok else 1)
