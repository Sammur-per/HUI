class_name InteractionController
extends RefCounted

var objects: Array[Node2D] = []

func nearest(point: Vector2) -> Node2D:
	var chosen: Node2D
	var distance := INF
	for object in objects:
		var candidate := point.distance_to(object.position)
		if object.is_visible_in_tree() and object.remaining > 0 and candidate <= object.data.trigger_radius and candidate < distance:
			chosen = object
			distance = candidate
	return chosen
