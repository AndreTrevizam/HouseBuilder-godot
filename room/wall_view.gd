class_name WallView
extends Node3D
## Uma das quatro paredes. Quando está na frente da câmera, aparece cortada, mas sua sombra continua inteira.

const CUT_HEIGHT := 0.3
const CUT_MATERIAL: StandardMaterial3D = preload("res://room/cut_wall.tres")
const CATALOG: Catalog = preload("res://furniture/catalog.tres")

@export_range(0, 3) var wall := 0

var _drawn := []

@onready var _visible_part: MeshInstance3D = $VisiblePart
@onready var _shadow: MeshInstance3D = $Shadow
@onready var _highlight: MeshInstance3D = $Highlight
@onready var _body: StaticBody3D = $Body
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	_body.set_meta("thing", self)


func show_wall(layout: RoomLayout, cut_walls: Array[bool]) -> void:
	var is_cut := cut_walls[wall]
	var before := _extension(is_cut, cut_walls[(wall + 3) % 4])
	var after := _extension(is_cut, cut_walls[(wall + 1) % 4])
	var length := layout.wall_length(wall) + before + after
	var holes: Array[Rect2] = []
	for item in layout.items:
		if item.wall == wall and item.data.attachment == ItemData.Attachment.OPENING:
			var hole := PlacementRules.wall_rect(item)
			hole.position.x += before
			holes.append(hole)

	var start := layout.wall_point(wall, -before)
	position = Vector3(start.x, 0, start.y)
	rotation.y = RoomLayout.wall_rotation(wall)
	var shape := [length, layout.ceiling_height, holes, is_cut]
	if shape != _drawn:
		_drawn = shape
		_rebuild(length, layout.ceiling_height, holes, is_cut)
	_paint(layout, is_cut)
	show_selection()


func show_selection() -> void:
	_highlight.visible = Builder.selected_wall == wall


# Nos cantos, só uma das paredes ocupa a quina: a inteira, ou a do fundo e a da frente.
func _extension(is_cut: bool, is_neighbor_cut: bool) -> float:
	var owns_corner := is_neighbor_cut if is_cut != is_neighbor_cut else wall % 2 == 0
	return WallMesh.HALF if owns_corner else -WallMesh.HALF


func _rebuild(length: float, height: float, holes: Array[Rect2], is_cut: bool) -> void:
	var whole := WallMesh.build(length, height, holes)
	_shadow.mesh = whole
	_shadow.visible = is_cut
	_visible_part.mesh = WallMesh.build(length, CUT_HEIGHT, holes) if is_cut else whole
	_highlight.mesh = _visible_part.mesh
	_shape.shape = _visible_part.mesh.create_trimesh_shape()


func _paint(layout: RoomLayout, is_cut: bool) -> void:
	var outer := CATALOG.find_finish(layout.outer_finishes[wall]).material
	_visible_part.set_surface_override_material(WallMesh.INNER, CATALOG.find_finish(layout.inner_finishes[wall]).material)
	_visible_part.set_surface_override_material(WallMesh.OUTER, outer)
	_visible_part.set_surface_override_material(WallMesh.EDGE, CUT_MATERIAL if is_cut else outer)
