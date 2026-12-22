class_name WeatherData
extends Resource
## Um clima que o jogador pode escolher.

enum Falling { NOTHING, RAIN, SNOW }

@export var id: String
@export var name: String
@export var icon: Texture2D
## Quanto do sol atravessa as nuvens, de 0 a 1.
@export var sunlight := 1.0
@export var clouds := 0
@export var falling := Falling.NOTHING
@export var has_fog := false
@export var has_lightning := false

@export_group("Som")
@export var rain_volume := 0.0
@export var wind_volume := 0.0
## Se pássaros cantam de dia e grilos à noite.
@export var birds_sing := false
@export var crickets_sing := false
