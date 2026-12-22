class_name PlacementRules
extends RefCounted
## Decide se um item pode ficar onde está.
##
## As funções devolvem o motivo da recusa, pronto para mostrar ao jogador, ou "" se está tudo certo.

const OUTSIDE := "Não cabe aí. Tente mais para dentro do cômodo."
const OCCUPIED := "Já tem algo nesse lugar."
const NEEDS_TOP := "Esse item precisa ficar em cima de um móvel."
const TOO_TALL := "Esse móvel é mais alto que o teto."

const WALL_END_MARGIN := 0.1
const CEILING_MARGIN := 0.05
const TOLERANCE := 0.0001


static func problem(layout: RoomLayout, item: PlacedItem) -> String:
	match item.data.attachment:
		ItemData.Attachment.SURFACE:
			return _problem_on_top(layout, item)
		ItemData.Attachment.WALL:
			return "" if _fits_on_wall(layout, item) else OUTSIDE
		ItemData.Attachment.OPENING:
			return "" if _fits_on_wall(layout, item) else OCCUPIED
	return _problem_on_floor_or_ceiling(layout, item)


static func everything_fits(layout: RoomLayout) -> bool:
	return layout.items.all(func(item: PlacedItem) -> bool: return problem(layout, item).is_empty())


static func overlaps(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for shape in Geometry2D.intersect_polygons(a, b):
		var bounds := Rect2(shape[0], Vector2.ZERO)
		for point in shape:
			bounds = bounds.expand(point)
		if bounds.size.x > TOLERANCE and bounds.size.y > TOLERANCE:
			return true
	return false


static func _problem_on_floor_or_ceiling(layout: RoomLayout, item: PlacedItem) -> String:
	var footprint := layout.footprint_of(item)
	if not _is_inside(footprint, layout.area.grow(-RoomLayout.WALL_THICKNESS / 2.0)):
		return OUTSIDE
	if item.data.attachment == ItemData.Attachment.RUG:
		return ""
	if item.data.size.y > layout.ceiling_height + TOLERANCE:
		return TOO_TALL
	for other in layout.items:
		if other.id != item.id and other.data.attachment == item.data.attachment:
			if overlaps(footprint, layout.footprint_of(other)):
				return OCCUPIED
	return ""


static func _problem_on_top(layout: RoomLayout, item: PlacedItem) -> String:
	var parent := layout.find(item.parent_id)
	if parent == null or not parent.data.has_top() or parent.id == item.id or parent in layout.items_on(item.id):
		return NEEDS_TOP
	var footprint := _footprint_on_top(item)
	if not _is_inside(footprint, Rect2(-parent.data.top_size / 2.0, parent.data.top_size)):
		return NEEDS_TOP
	for other in layout.items:
		if other.id != item.id and other.data.attachment == ItemData.Attachment.SURFACE and other.parent_id == parent.id:
			if overlaps(footprint, _footprint_on_top(other)):
				return OCCUPIED
	return ""


static func _footprint_on_top(item: PlacedItem) -> PackedVector2Array:
	var at := Transform3D(Basis(Vector3.UP, item.rotation), Vector3(item.position.x, 0, item.position.y))
	return RoomLayout.rectangle(at, Vector2(item.data.size.x, item.data.size.z))


static func _fits_on_wall(layout: RoomLayout, item: PlacedItem) -> bool:
	var rect := wall_rect(item)
	var margin := Vector2(WALL_END_MARGIN, 0)
	var top := layout.ceiling_height - CEILING_MARGIN
	var free := Rect2(margin, Vector2(layout.wall_length(item.wall) - WALL_END_MARGIN * 2.0, top))
	if not free.grow(TOLERANCE).encloses(rect):
		return false
	for other in layout.items:
		if other.id != item.id and other.data.is_on_wall() and other.wall == item.wall:
			if rect.grow(-TOLERANCE).intersects(wall_rect(other)):
				return false
	return true


## O retângulo que o item ocupa visto de frente para a parede.
static func wall_rect(item: PlacedItem) -> Rect2:
	var size := item.data.size
	return Rect2(item.position.x - size.x / 2.0, item.position.y, size.x, size.y)


static func _is_inside(polygon: PackedVector2Array, rect: Rect2) -> bool:
	var allowed := rect.grow(TOLERANCE)
	for point in polygon:
		if not allowed.has_point(point):
			return false
	return true
