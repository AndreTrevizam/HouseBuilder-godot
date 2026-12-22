class_name TestSuite
extends RefCounted
## O básico para os testes de regras: conferir valores e montar cômodos.

const CATALOG: Catalog = preload("res://furniture/catalog.tres")

var problems: Array[String] = []


func equal(actual: Variant, expected: Variant, what := "") -> void:
	if actual != expected:
		problems.append("%s esperado %s, veio %s" % [what, expected, actual])


func near(actual: float, expected: float, what := "") -> void:
	if absf(actual - expected) > 0.001:
		problems.append("%s esperado %s, veio %s" % [what, expected, actual])


func item(id: String, at := Vector2.ZERO, rotation := 0.0) -> PlacedItem:
	var placed := PlacedItem.create(CATALOG.find_item(id))
	placed.position = at
	placed.rotation = rotation
	return placed


func on_wall(id: String, wall: int, at: Vector2) -> PlacedItem:
	var placed := item(id, at)
	placed.wall = wall
	return placed


func on_top(id: String, parent: PlacedItem, at := Vector2.ZERO) -> PlacedItem:
	var placed := item(id, at)
	placed.parent_id = parent.id
	return placed


func room_with(items: Array[PlacedItem]) -> RoomLayout:
	var layout := RoomLayout.new()
	for placed in items:
		equal(RoomEdits.add(layout, placed), "", "colocar %s:" % placed.data.id)
	return layout
