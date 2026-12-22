class_name Walker
extends RefCounted
## Decide por onde dá para andar dentro do cômodo.

const BODY_RADIUS := 0.25
const BLOCKING_HEIGHT := 0.5
const LONGEST_STEP := 0.05
const SPAWN_GRID := 0.25


## Anda de [param from] na direção [param step], deslizando ao encostar em algo.
static func walk(layout: RoomLayout, from: Vector2, step: Vector2) -> Vector2:
	var obstacles := _obstacles(layout)
	var position := _keep_inside(layout, from)
	var parts := maxi(1, ceili(step.length() / LONGEST_STEP))
	for i in parts:
		for axis: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var next := _keep_inside(layout, position + axis / parts)
			if not _touches(next, obstacles, BODY_RADIUS):
				position = next
	return position


## O lugar livre mais próximo do centro.
static func find_start(layout: RoomLayout) -> Vector2:
	var center := layout.area.get_center()
	var obstacles := _obstacles(layout)
	var best := center
	var best_distance := INF
	var steps := Vector2i(layout.area.size / 2.0 / SPAWN_GRID)
	for x in range(-steps.x, steps.x + 1):
		for y in range(-steps.y, steps.y + 1):
			var spot := center + Vector2(x, y) * SPAWN_GRID
			var is_free := spot == _keep_inside(layout, spot) and not _touches(spot, obstacles, BODY_RADIUS * 1.4)
			if is_free and spot.distance_to(center) < best_distance:
				best = spot
				best_distance = spot.distance_to(center)
	return best


static func _obstacles(layout: RoomLayout) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for item in layout.items:
		if item.data.attachment == ItemData.Attachment.FLOOR and item.data.size.y >= BLOCKING_HEIGHT:
			found.append(layout.footprint_of(item))
	return found


static func _keep_inside(layout: RoomLayout, point: Vector2) -> Vector2:
	var free := layout.area.grow(-RoomLayout.WALL_THICKNESS / 2.0 - BODY_RADIUS)
	return point.clamp(free.position, free.end)


static func _touches(point: Vector2, obstacles: Array[PackedVector2Array], radius: float) -> bool:
	for polygon in obstacles:
		if Geometry2D.is_point_in_polygon(point, polygon):
			return true
		for i in polygon.size():
			var closest := Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])
			if point.distance_to(closest) < radius:
				return true
	return false
