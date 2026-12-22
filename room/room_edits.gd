class_name RoomEdits
extends RefCounted
## As mudanças que o jogador pode fazer no cômodo.
##
## Cada função altera [param layout] e devolve o motivo da recusa, ou "" se deu certo.
## Use com [method Room.edit], que trabalha em uma cópia e descarta o que foi recusado.

const MISSING := "Esse item não existe mais."
const WRONG_SIZE := "O cômodo precisa ter entre 2 e 12 metros de lado."
const BLOCKED := "Tem coisa no caminho. Mova os móveis antes."

const MIN_SIDE := 2.0
const MAX_SIDE := 12.0
const SIDE_STEP := 0.5
const MIN_CEILING := 2.2
const MAX_CEILING := 4.0
const CEILING_STEP := 0.1

const DUPLICATE_STEP := 0.25
const DUPLICATE_TRIES := 8
const WALL_SIDES: Array[Side] = [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]


static func add(layout: RoomLayout, item: PlacedItem) -> String:
	layout.items.append(item.copy())
	return PlacementRules.problem(layout, item)


## Troca propriedades de um item, por exemplo [code]{"rotation": PI}[/code].
static func change(layout: RoomLayout, id: String, values: Dictionary[String, Variant]) -> String:
	var item := layout.find(id)
	if item == null:
		return MISSING
	for property in values:
		item.set(property, values[property])
	var problem := PlacementRules.problem(layout, item)
	if problem.is_empty():
		for child in layout.items_on(id):
			if PlacementRules.problem(layout, child):
				return PlacementRules.OCCUPIED
	return problem


static func remove(layout: RoomLayout, id: String) -> String:
	var item := layout.find(id)
	if item == null:
		return MISSING
	for child in layout.items_on(id):
		layout.items.erase(child)
	layout.items.erase(item)
	return ""


## Copia o item, e o que está em cima dele, para o lugar livre mais próximo.
static func clone(layout: RoomLayout, id: String, copy_id: String) -> String:
	var original := layout.find(id)
	if original == null:
		return MISSING
	var twin := original.copy()
	twin.id = copy_id
	for i in range(1, DUPLICATE_TRIES + 1):
		for direction: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			var shift := direction * i * DUPLICATE_STEP
			if original.data.is_on_wall():
				shift = Vector2(shift.x + shift.y, 0)
			twin.position = original.position + shift
			if PlacementRules.problem(layout, twin).is_empty():
				_copy_children(layout, id, copy_id)
				layout.items.append(twin)
				return ""
	return PlacementRules.OCCUPIED


static func _copy_children(layout: RoomLayout, from_id: String, to_id: String) -> void:
	for child in layout.items_on(from_id):
		if child.parent_id == from_id:
			var twin := child.copy()
			twin.id = PlacedItem.new_id()
			twin.parent_id = to_id
			_copy_children(layout, child.id, twin.id)
			layout.items.append(twin)


## Empurra uma parede para fora (positivo) ou para dentro (negativo).
static func move_wall(layout: RoomLayout, wall: int, distance: float) -> String:
	var points: Dictionary[PlacedItem, Vector2] = {}
	for item in layout.items:
		if item.data.is_on_wall():
			points[item] = layout.wall_point(item.wall, item.position.x)
	layout.area = layout.area.grow_side(WALL_SIDES[wall], snappedf(distance, SIDE_STEP))
	for item in points:
		item.position.x = snappedf(layout.wall_offset(item.wall, points[item]), 0.001)
	var sides := layout.area.size
	if minf(sides.x, sides.y) < MIN_SIDE or maxf(sides.x, sides.y) > MAX_SIDE:
		return WRONG_SIZE
	return "" if PlacementRules.everything_fits(layout) else BLOCKED


static func set_ceiling_height(layout: RoomLayout, height: float) -> String:
	layout.ceiling_height = snappedf(clampf(height, MIN_CEILING, MAX_CEILING), CEILING_STEP)
	return "" if PlacementRules.everything_fits(layout) else BLOCKED
