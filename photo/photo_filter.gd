class_name PhotoFilter
extends Resource
## Um filtro de cor para as fotos.

@export var name: String
@export_range(-1, 1) var hue := 0.0
@export_range(-1, 1) var saturation := 0.0
@export_range(-1, 1) var brightness := 0.0
@export_range(-1, 1) var contrast := 0.0
@export_range(0, 1) var noise := 0.0
@export_range(0, 1) var vignette := 0.0


func apply_to(material: ShaderMaterial) -> void:
	for setting: String in ["hue", "saturation", "brightness", "contrast", "noise", "vignette"]:
		material.set_shader_parameter(setting, get(setting))
