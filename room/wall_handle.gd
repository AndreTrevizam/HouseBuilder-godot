class_name WallHandle
extends Node3D
## A seta do lado de fora que empurra uma parede.

const GAP := 0.55

@export_range(0, 3) var wall := 0


func _ready() -> void:
	$Body.set_meta("thing", self)


func follow(layout: RoomLayout) -> void:
	var middle := layout.wall_point(wall, layout.wall_length(wall) / 2.0) - RoomLayout.INWARDS[wall] * GAP
	position = Vector3(middle.x, 0, middle.y)
	rotation.y = RoomLayout.wall_rotation(wall)


func set_shown(shown: bool) -> void:
	visible = shown
	$Body.collision_layer = 1 if shown else 0
