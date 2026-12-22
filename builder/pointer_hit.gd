class_name PointerHit
extends RefCounted
## O ponto do cômodo para onde o jogador está apontando.

var point := Vector3.ZERO
var item_id := ""
var wall := -1
## Verdadeiro na seta que empurra a parede [member wall].
var is_handle := false


static func on_floor(at: Vector3) -> PointerHit:
	var hit := PointerHit.new()
	hit.point = at
	return hit


## Leva o item para este ponto. Devolve false se ele não pode se apoiar aqui.
func place(layout: RoomLayout, item: PlacedItem, grid: float) -> bool:
	match item.data.attachment:
		ItemData.Attachment.WALL, ItemData.Attachment.OPENING:
			return _place_on_wall(layout, item, grid)
		ItemData.Attachment.SURFACE:
			return _place_on_top(layout, item, grid)
	item.position = Vector2(snappedf(point.x, grid), snappedf(point.z, grid))
	return true


func _place_on_wall(layout: RoomLayout, item: PlacedItem, grid: float) -> bool:
	if wall < 0:
		return false
	var height := 0.0 if item.data.stays_on_floor else maxf(0.0, snappedf(point.y - item.data.size.y / 2.0, grid))
	item.wall = wall
	item.position = Vector2(snappedf(layout.wall_offset(wall, Vector2(point.x, point.z)), grid), height)
	return true


func _place_on_top(layout: RoomLayout, item: PlacedItem, grid: float) -> bool:
	var parent := _highest_top(layout, item.id)
	if parent == null:
		return false
	var local := layout.transform_of(parent).affine_inverse() * point
	item.parent_id = parent.id
	item.position = Vector2(snappedf(local.x, grid), snappedf(local.z, grid))
	return true


func _highest_top(layout: RoomLayout, moving_id: String) -> PlacedItem:
	var moving := layout.items_on(moving_id)
	var best: PlacedItem
	var best_height := -INF
	for item in layout.items:
		if not item.data.has_top() or item.id == moving_id or item in moving:
			continue
		var at := layout.transform_of(item)
		var height := at.origin.y + item.data.top_height
		var top := RoomLayout.rectangle(at, item.data.top_size)
		if height > best_height and Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), top):
			best = item
			best_height = height
	return best
