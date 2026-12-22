class_name PlacedItem
extends RefCounted
## Um item colocado no cômodo.
##
## O significado de [member position] depende de onde o item se apoia:
## no piso e no teto é (x, z); em cima de um móvel é (x, z) a partir do centro dele;
## na parede é (distância do começo da parede, altura).

var id: String
var data: ItemData
var position := Vector2.ZERO
var rotation := 0.0
var color := 0
var light_on := true
var wall := 0
var parent_id := ""


static func create(item: ItemData) -> PlacedItem:
	var placed := PlacedItem.new()
	placed.id = new_id()
	placed.data = item
	return placed


static func new_id() -> String:
	return "%08x%08x" % [randi(), randi()]


func copy() -> PlacedItem:
	var other := PlacedItem.new()
	other.id = id
	other.data = data
	other.position = position
	other.rotation = rotation
	other.color = color
	other.light_on = light_on
	other.wall = wall
	other.parent_id = parent_id
	return other


func to_dict() -> Dictionary:
	return {
		"id": id,
		"item": data.id,
		"x": position.x,
		"y": position.y,
		"rotation": rotation,
		"color": color,
		"light_on": light_on,
		"wall": wall,
		"parent": parent_id,
	}
