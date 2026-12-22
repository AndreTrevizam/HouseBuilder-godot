class_name RoomFile
extends RefCounted
## Transforma um cômodo em texto JSON e de volta.

const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const VERSION := 1
const INVALID := "Esse arquivo não é um cantinho válido."

var id: String
var title: String
var layout: RoomLayout
var hour: float
var weather: WeatherData
var saved_at: int
## Quantos itens foram retirados porque não existem mais no catálogo.
var removed := 0


static func write(room_id: String, room_title: String, room_layout: RoomLayout, room_hour: float, room_weather: WeatherData) -> String:
	return JSON.stringify({
		"version": VERSION,
		"id": room_id,
		"title": room_title,
		"hour": room_hour,
		"weather": room_weather.id,
		"saved_at": int(Time.get_unix_time_from_system()),
		"layout": room_layout.to_dict(),
	}, "  ", false, true)


## Devolve null se o texto não for um cantinho válido.
static func read(text: String) -> RoomFile:
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return null
	var data: Dictionary = parser.data
	if not _has_fields(data, {"version": TYPE_FLOAT, "id": TYPE_STRING, "title": TYPE_STRING, "layout": TYPE_DICTIONARY}):
		return null
	if int(data.version) != VERSION or not _is_safe_id(data.id):
		return null
	var file := RoomFile.new()
	file.id = data.id
	file.title = str(data.title).left(60)
	file.hour = clampf(_number(data, "hour", Room.DEFAULT_HOUR), 0.0, 24.0)
	file.weather = CATALOG.find_weather(str(data.get("weather", "")))
	file.saved_at = int(_number(data, "saved_at", 0.0))
	file.layout = file._read_layout(data.layout)
	return file if file.layout and PlacementRules.everything_fits(file.layout) else null


func _read_layout(data: Dictionary) -> RoomLayout:
	var numbers := {"x": TYPE_FLOAT, "z": TYPE_FLOAT, "width": TYPE_FLOAT, "depth": TYPE_FLOAT, "ceiling_height": TYPE_FLOAT}
	if not _has_fields(data, numbers) or not _has_fields(data, {"items": TYPE_ARRAY}):
		return null
	var result := RoomLayout.new()
	result.area = Rect2(data.x, data.z, data.width, data.depth)
	result.ceiling_height = data.ceiling_height
	var sides := result.area.size
	if minf(sides.x, sides.y) < RoomEdits.MIN_SIDE or maxf(sides.x, sides.y) > RoomEdits.MAX_SIDE:
		return null
	if result.ceiling_height < RoomEdits.MIN_CEILING or result.ceiling_height > RoomEdits.MAX_CEILING:
		return null
	result.floor_finish = _finish(data.get("floor"), result.floor_finish)
	result.ceiling_finish = _finish(data.get("ceiling"), result.ceiling_finish)
	_read_walls(data.get("inner_walls"), result.inner_finishes)
	_read_walls(data.get("outer_walls"), result.outer_finishes)
	for entry: Variant in data.items:
		var item := _read_item(entry)
		if item and result.find(item.id) == null:
			result.items.append(item)
		else:
			removed += 1
	_remove_orphans(result)
	return result


func _read_item(entry: Variant) -> PlacedItem:
	if not entry is Dictionary or not _has_fields(entry, {"id": TYPE_STRING, "item": TYPE_STRING, "x": TYPE_FLOAT, "y": TYPE_FLOAT}):
		return null
	var item := PlacedItem.new()
	item.id = entry.id
	item.data = CATALOG.find_item(entry.item)
	if item.data == null:
		return null
	item.position = Vector2(entry.x, entry.y)
	item.rotation = _number(entry, "rotation", 0.0)
	item.color = clampi(int(_number(entry, "color", 0.0)), 0, item.data.palette.colors.size() - 1)
	item.wall = clampi(int(_number(entry, "wall", 0.0)), 0, RoomLayout.WALL_COUNT - 1)
	item.light_on = entry.get("light_on", true) == true
	item.parent_id = str(entry.get("parent", ""))
	return item


func _remove_orphans(target: RoomLayout) -> void:
	var orphans := target.items.filter(func(item: PlacedItem) -> bool:
		return item.data.attachment == ItemData.Attachment.SURFACE and target.find(item.parent_id) == null
	)
	for orphan: PlacedItem in orphans:
		target.items.erase(orphan)
	removed += orphans.size()
	if not orphans.is_empty():
		_remove_orphans(target)


static func _read_walls(source: Variant, into: Array[String]) -> void:
	if source is Array and source.size() == into.size():
		for i in into.size():
			into[i] = _finish(source[i], into[i])


static func _finish(finish_id: Variant, fallback: String) -> String:
	return finish_id if finish_id is String and CATALOG.find_finish(finish_id) else fallback


static func _has_fields(data: Dictionary, types: Dictionary) -> bool:
	return types.keys().all(func(key: String) -> bool: return typeof(data.get(key)) == types[key])


static func _number(data: Dictionary, key: String, fallback: float) -> float:
	return data[key] if typeof(data.get(key)) == TYPE_FLOAT and is_finite(data[key]) else fallback


# O id vira nome de arquivo, então não pode conter pastas.
static func _is_safe_id(text: String) -> bool:
	return text.length() == 16 and text.is_valid_hex_number()
