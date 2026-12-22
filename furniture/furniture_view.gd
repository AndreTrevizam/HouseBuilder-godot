class_name FurnitureView
extends Node3D
## Mostra um item do cômodo: modelo, cor, luz acesa e contorno de seleção.

const REFUSED_COLOR := Color("e86a6a")
const GHOST_ALPHA := 0.55
const LAMP_MATERIALS: Array[String] = ["lamp", "bulb"]
const LAMP_GLOW := 1.1

# Itens com a mesma aparência dividem os materiais, que nunca são descartados.
static var _materials: Dictionary[Array, StandardMaterial3D] = {}

var item: PlacedItem

var _model: Node3D
var _look := []

@onready var _outline: MeshInstance3D = $Outline


## [param ghost] desenha o item transparente; [param refused], em vermelho.
func show_item(new_item: PlacedItem, at: Transform3D, selected := false, ghost := false, refused := false) -> void:
	item = new_item
	transform = at
	if _model == null:
		_add_model(ghost)
	var look := [item.color, item.light_on, ghost, refused]
	if look != _look:
		_look = look
		_dress(ghost, refused)
	_outline.visible = selected


## Itens escondidos também deixam de receber cliques.
func set_shown(shown: bool) -> void:
	visible = shown
	for body: StaticBody3D in _model.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 1 if shown else 0


func bodies() -> Array[RID]:
	var found: Array[RID] = []
	for body: StaticBody3D in _model.find_children("*", "StaticBody3D", true, false):
		found.append(body.get_rid())
	return found


func _add_model(ghost: bool) -> void:
	_model = item.data.scene.instantiate()
	add_child(_model)
	_outline.scale = item.data.size + Vector3.ONE * 0.04
	_outline.position.y = item.data.size.y / 2.0
	if ghost:
		return
	add_to_group("furniture")
	for mesh in _meshes():
		mesh.create_trimesh_collision()
	for body: StaticBody3D in _model.find_children("*", "StaticBody3D", true, false):
		body.set_meta("thing", self)


func _dress(ghost: bool, refused: bool) -> void:
	for mesh in _meshes():
		for surface in mesh.mesh.get_surface_count():
			var original: StandardMaterial3D = mesh.mesh.surface_get_material(surface)
			mesh.set_surface_override_material(surface, _shared_material(original, ghost, refused))
		if ghost:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _shared_material(original: StandardMaterial3D, ghost: bool, refused: bool) -> StandardMaterial3D:
	var key := [original, item.data, _look]
	if not key in _materials:
		_materials[key] = _painted(original.duplicate(), ghost, refused)
	return _materials[key]


func _painted(material: StandardMaterial3D, ghost: bool, refused: bool) -> StandardMaterial3D:
	var part := material.resource_name
	var color := item.data.color_at(item.color)
	if part in item.data.painted_materials:
		material.albedo_color = color
	elif part in item.data.darker_materials:
		material.albedo_color = color * ItemData.DARKER
	if refused:
		material.albedo_color = REFUSED_COLOR
	if ghost:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = GHOST_ALPHA
	elif part in LAMP_MATERIALS and item.data.has_light() and item.light_on:
		material.emission_enabled = true
		material.emission = color if part == "bulb" else item.data.light_color
		material.emission_energy_multiplier = LAMP_GLOW
	return material


func _meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	found.assign(_model.find_children("*", "MeshInstance3D", true, false))
	return found
