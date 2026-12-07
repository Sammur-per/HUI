extends RArtSampleContracts
const FOX := "creek.b1_fox_01"
const CLIPS := ["idle","walk","run","sniff","listen","rest"]

func actor_actions(use:Dictionary) -> Array:
	if use.entity_instance_id==FOX and use.asset_id=="hui.m4b.animation.fox.v1":
		return CLIPS
	return super.actor_actions(use)
