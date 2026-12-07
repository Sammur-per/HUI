extends RefCounted
## Resolve one physical water contact for rendering, spatial audio and the journal.
const REACH := 36.0

static func resolve(forest:B2PlayableForest, requested:Variant=null)->Dictionary:
	var foot:Vector2=forest.player.global_position
	var water=forest.stream
	var uv:Vector2=water.world_to_uv(foot)
	var bank:Vector2=water.bank_profile(uv.x)
	var side:=signf(uv.y-bank.x)
	if side==0. or water.water_contains(foot) or not forest._free_position(foot):
		return {"ok":false,"reason":"invalid_foot"}
	var point:Vector2=water.uv_to_world(Vector2(uv.x,bank.x+side*(bank.y-.004)))
	if requested!=null:
		if not requested is Vector2:return {"ok":false,"reason":"invalid_point"}
		point=requested
	uv=water.world_to_uv(point)
	if not water.water_contains(point) or foot.distance_to(point)>REACH:
		return {"ok":false,"reason":"out_of_reach"}
	# The longitudinal projection clamps at both ends of the stream mesh.
	if point.distance_to(water.uv_to_world(uv))>2.:
		return {"ok":false,"reason":"outside_mesh"}
	bank=water.bank_profile(uv.x)
	if side*(uv.y-bank.x)<bank.y-.025:
		return {"ok":false,"reason":"deep_water"}
	var shore:Vector2=water.uv_to_world(Vector2(uv.x,bank.x+side*(bank.y+.004)))
	var ray:=PhysicsRayQueryParameters2D.create(foot,shore,1,[forest.player.get_rid()])
	if not forest.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return {"ok":false,"reason":"blocked_shore"}
	return {"ok":true,"point":point,"uv":uv}
