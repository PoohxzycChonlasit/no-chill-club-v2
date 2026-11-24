class_name ClubNavigation
extends RefCounted

const WALKABLE_BOUNDS := Rect2(24.0, 142.0, 312.0, 421.0)
const OBSTACLES: Array[Rect2] = [
	Rect2(42.0, 161.0, 103.0, 52.0),
	Rect2(237.0, 158.0, 91.0, 53.0),
	Rect2(37.0, 248.0, 69.0, 45.0)
]

func is_walkable(point: Vector2) -> bool:
	if not WALKABLE_BOUNDS.has_point(point):
		return false
	for obstacle: Rect2 in OBSTACLES:
		if obstacle.has_point(point):
			return false
	return true

func build_route(start: Vector2, destination: Vector2, zone: String) -> Array[Vector2]:
	var waypoint := Vector2(180.0, 292.0)
	match zone:
		"social", "watch":
			waypoint = Vector2(139.0, 300.0)
		"bar":
			waypoint = Vector2(220.0, 239.0)
		"entrance":
			waypoint = Vector2(180.0, 500.0)
		_:
			waypoint = Vector2(180.0, 292.0)
	var route: Array[Vector2] = []
	if start.distance_to(waypoint) > 12.0:
		route.append(waypoint)
	if waypoint.distance_to(destination) > 8.0:
		route.append(destination)
	if not _segments_are_safe(start, route):
		route.clear()
		var center := Vector2(180.0, 292.0)
		if start.distance_to(center) > 12.0:
			route.append(center)
		if center.distance_to(destination) > 8.0:
			route.append(destination)
	if not _segments_are_safe(start, route):
		return []
	return route

func _segments_are_safe(start: Vector2, route: Array[Vector2]) -> bool:
	var previous := start
	for point: Vector2 in route:
		if not is_walkable(point):
			return false
		var distance := previous.distance_to(point)
		var samples := maxi(1, ceili(distance / 8.0))
		for sample: int in range(1, samples):
			var along := float(sample) / float(samples)
			if not is_walkable(previous.lerp(point, along)):
				return false
		previous = point
	return true
