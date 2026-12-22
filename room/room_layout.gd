class_name RoomLayout
extends RefCounted
## As medidas, os acabamentos e os itens de um cômodo.
##
## O cômodo é um retângulo com quatro paredes numeradas: 0 fundo, 1 direita, 2 frente e 3 esquerda.

const WALL_THICKNESS := 0.15
const WALL_COUNT := 4

const DIRECTIONS: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const INWARDS: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]

var area := Rect2(-2, -2, 4, 4)
var ceiling_height := 2.6
var floor_finish := "piso-madeira-clara"
var ceiling_finish := "teto-branco"
var inner_finishes: Array[String] = ["parede-creme", "parede-creme", "parede-creme", "parede-creme"]
var outer_finishes: Array[String] = [
	"parede-externa-branca", "parede-externa-branca", "parede-externa-branca", "parede-externa-branca",
]
var items: Array[PlacedItem] = []


func copy() -> RoomLayout:
	var other := RoomLayout.new()
	other.area = area
	other.ceiling_height = ceiling_height
	other.floor_finish = floor_finish
	other.ceiling_finish = ceiling_finish
	other.inner_finishes = inner_finishes.duplicate()
	other.outer_finishes = outer_finishes.duplicate()
	for item in items:
		other.items.append(item.copy())
	return other


func to_dict() -> Dictionary:
	return {
		"x": area.position.x,
		"z": area.position.y,
		"width": area.size.x,
		"depth": area.size.y,
		"ceiling_height": ceiling_height,
		"floor": floor_finish,
		"ceiling": ceiling_finish,
		"inner_walls": inner_finishes.duplicate(),
		"outer_walls": outer_finishes.duplicate(),
		"items": items.map(func(item: PlacedItem) -> Dictionary: return item.to_dict()),
	}


func is_same_as(other: RoomLayout) -> bool:
	return to_dict() == other.to_dict()


func find(id: String) -> PlacedItem:
	for item in items:
		if item.id == id:
			return item
	return null


## Tudo que está apoiado no item, direta ou indiretamente.
func items_on(id: String) -> Array[PlacedItem]:
	var found: Array[PlacedItem] = []
	for item in items:
		if item.data.attachment == ItemData.Attachment.SURFACE and item.parent_id == id:
			found.append(item)
			found.append_array(items_on(item.id))
	return found


func wall_start(wall: int) -> Vector2:
	match wall:
		0: return area.position
		1: return Vector2(area.end.x, area.position.y)
		2: return area.end
		_: return Vector2(area.position.x, area.end.y)


func wall_length(wall: int) -> float:
	return area.size.x if wall % 2 == 0 else area.size.y


func wall_point(wall: int, offset: float) -> Vector2:
	return wall_start(wall) + DIRECTIONS[wall] * offset


func wall_offset(wall: int, point: Vector2) -> float:
	return (point - wall_start(wall)).dot(DIRECTIONS[wall])


## Rotação que vira a frente de um item para dentro do cômodo.
static func wall_rotation(wall: int) -> float:
	return atan2(INWARDS[wall].x, INWARDS[wall].y)


func transform_of(item: PlacedItem) -> Transform3D:
	var data := item.data
	var basis := Basis(Vector3.UP, item.rotation)
	match data.attachment:
		ItemData.Attachment.CEILING:
			return Transform3D(basis, Vector3(item.position.x, ceiling_height - data.size.y, item.position.y))
		ItemData.Attachment.WALL, ItemData.Attachment.OPENING:
			var point := wall_point(item.wall, item.position.x)
			if data.attachment == ItemData.Attachment.WALL:
				point += INWARDS[item.wall] * (WALL_THICKNESS + data.size.z) / 2.0
			return Transform3D(Basis(Vector3.UP, wall_rotation(item.wall)), Vector3(point.x, item.position.y, point.y))
		ItemData.Attachment.SURFACE:
			var parent := find(item.parent_id)
			if parent == null:
				return Transform3D.IDENTITY
			var local := Transform3D(basis, Vector3(item.position.x, parent.data.top_height, item.position.y))
			return transform_of(parent) * local
	return Transform3D(basis, Vector3(item.position.x, 0, item.position.y))


## O retângulo que o item ocupa visto de cima.
func footprint_of(item: PlacedItem) -> PackedVector2Array:
	return rectangle(transform_of(item), Vector2(item.data.size.x, item.data.size.z))


static func rectangle(at: Transform3D, size: Vector2) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var point := at * Vector3(corner.x * size.x / 2.0, 0, corner.y * size.y / 2.0)
		corners.append(Vector2(point.x, point.z))
	return corners
