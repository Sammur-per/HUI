extends SceneTree

func _initialize() -> void:
	var failed := false
	for fact in FactsData.load_all().facts:
		if not fact.verified or fact.source == "待核对" or fact.source_title == "待核对":
			print("FAIL Release：知识未核对：", fact.id)
			failed = true
	if not failed:
		print("PASS Release：全部知识有来源且已人工核对")
	quit(1 if failed else 0)
