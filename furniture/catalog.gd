class_name Catalog
extends Resource
## Tudo que o jogador pode escolher: itens, acabamentos e climas.

const ACCENTS := {
	"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e", "ê": "e", "í": "i",
	"ó": "o", "ô": "o", "õ": "o", "ú": "u", "ü": "u", "ç": "c",
}

@export var items: Array[ItemData]
@export var finishes: Array[SurfaceFinish]
@export var weathers: Array[WeatherData]


func find_item(id: String) -> ItemData:
	for item in items:
		if item.id == id:
			return item
	return null


func find_finish(id: String) -> SurfaceFinish:
	for finish in finishes:
		if finish.id == id:
			return finish
	return null


func find_weather(id: String) -> WeatherData:
	for weather in weathers:
		if weather.id == id:
			return weather
	return weathers[0]


func finishes_for(place: SurfaceFinish.Place) -> Array[SurfaceFinish]:
	return finishes.filter(func(finish: SurfaceFinish) -> bool: return finish.place == place)


func search(text: String, room := "", function := "") -> Array[ItemData]:
	var wanted := without_accents(text.strip_edges())
	return items.filter(func(item: ItemData) -> bool:
		return (
			(room.is_empty() or room in item.rooms)
			and (function.is_empty() or function in item.functions)
			and (wanted.is_empty() or without_accents(item.name).contains(wanted))
		)
	)


static func without_accents(text: String) -> String:
	var plain := text.to_lower()
	for letter: String in ACCENTS:
		plain = plain.replace(letter, ACCENTS[letter])
	return plain
