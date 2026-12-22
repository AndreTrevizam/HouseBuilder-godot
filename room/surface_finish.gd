class_name SurfaceFinish
extends Resource
## Um acabamento de parede, piso ou teto.

enum Place { WALL, FLOOR, CEILING }

@export var id: String
@export var name: String
@export var place := Place.WALL
@export var material: StandardMaterial3D
