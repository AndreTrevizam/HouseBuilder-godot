class_name ItemData
extends Resource
## Um item do catálogo.

enum Attachment { FLOOR, RUG, SURFACE, WALL, CEILING, OPENING }

const DARKER := 0.72

@export var id: String
@export var name: String
@export var rooms: PackedStringArray
@export var functions: PackedStringArray
@export var attachment := Attachment.FLOOR
@export var size := Vector3.ONE
## Portas ficam sempre no piso, mesmo presas à parede.
@export var stays_on_floor := false
@export var scene: PackedScene
@export var thumbnail: Texture2D

@export_group("Cor")
@export var palette: Palette
@export var painted_materials: PackedStringArray
@export var darker_materials: PackedStringArray

@export_group("Tampo")
@export var top_size := Vector2.ZERO
@export var top_height := 0.0

@export_group("Luz")
@export var light_energy := 0.0
@export var light_range := 0.0
@export var light_height := 0.0
@export var light_color := Color("ffd9a0")


func has_top() -> bool:
	return top_size != Vector2.ZERO


func has_light() -> bool:
	return light_energy > 0.0


func is_on_wall() -> bool:
	return attachment == Attachment.WALL or attachment == Attachment.OPENING


func color_at(index: int) -> Color:
	return palette.colors[clampi(index, 0, palette.colors.size() - 1)]
