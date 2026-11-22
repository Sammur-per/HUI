class_name InteractionController
extends RefCounted

var objects: Array[BerryBush] = []

func nearest(point: Vector2) -> BerryBush:
	var chosen: BerryBush
	var distance := INF
	for object in objects:
		var candidate := point.distance_to(object.position)
		if object.remaining > 0 and candidate <= object.data.trigger_radius and candidate < distance:
			chosen = object
			distance = candidate
	return chosen
