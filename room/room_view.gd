class_name RoomView
extends Node3D
## Desenha o cômodo aberto e acompanha cada mudança dele.

const FURNITURE_VIEW := preload("res://furniture/furniture_view.tscn")
const CATALOG: Catalog = preload("res://furniture/catalog.tres")
const BASE_HEIGHT := 0.25
const CEILING_THICKNESS := 0.1

## Dentro do cômodo as quatro paredes e o teto ficam visíveis.
var is_seen_from_inside := false:
	set(value):
		is_seen_from_inside = value
		_refresh()

var _views: Dictionary[String, FurnitureView] = {}
var _ghost: FurnitureView
var _cut_walls: Array[bool] = [false, false, false, false]

@onready var _floor: MeshInstance3D = $Floor
@onready var _floor_shape: CollisionShape3D = $Floor/Body/Shape
@onready var _base: MeshInstance3D = $Base
@onready var _ceiling: MeshInstance3D = $Ceiling
@onready var _walls: Array[Node] = $Walls.get_children()
@onready var _handles: Array[Node] = $Handles.get_children()


func _ready() -> void:
	$Floor/Body.set_meta("thing", self)
	Room.layout_changed.connect(_refresh)
	Builder.changed.connect(_refresh_items)
	_refresh()


func _process(_delta: float) -> void:
	var cut := _walls_facing_camera()
	if cut != _cut_walls:
		_cut_walls = cut
		_refresh()


func _walls_facing_camera() -> Array[bool]:
	var cut: Array[bool] = [false, false, false, false]
	var camera := get_viewport().get_camera_3d()
	if camera and not is_seen_from_inside:
		var eye := Vector2(camera.global_position.x, camera.global_position.z)
		for wall in RoomLayout.WALL_COUNT:
			cut[wall] = (eye - Room.layout.wall_start(wall)).dot(RoomLayout.INWARDS[wall]) < 0.0
	return cut


func _refresh() -> void:
	var layout := Room.layout
	var center := layout.area.get_center()
	var outer_size := layout.area.grow(RoomLayout.WALL_THICKNESS / 2.0).size
	_floor.position = Vector3(center.x, 0, center.y)
	_floor.mesh.size = layout.area.size
	_floor.material_override = _repeated(layout.floor_finish, layout.area.size)
	_floor_shape.shape.size = Vector3(layout.area.size.x, 0.02, layout.area.size.y)
	_base.position = Vector3(center.x, -BASE_HEIGHT / 2.0 - 0.001, center.y)
	_base.mesh.size = Vector3(outer_size.x, BASE_HEIGHT, outer_size.y)
	_ceiling.position = Vector3(center.x, layout.ceiling_height + CEILING_THICKNESS / 2.0, center.y)
	_ceiling.mesh.size = Vector3(outer_size.x, CEILING_THICKNESS, outer_size.y)
	_ceiling.material_override = _repeated(layout.ceiling_finish, layout.area.size)
	_ceiling.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_seen_from_inside
		else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	)
	for wall: WallView in _walls:
		wall.show_wall(layout, _cut_walls)
	for handle: WallHandle in _handles:
		handle.follow(layout)
	_refresh_items()


# O piso e o teto são uma malha só, então a textura precisa repetir para continuar com um metro.
func _repeated(finish_id: String, size: Vector2) -> StandardMaterial3D:
	var material: StandardMaterial3D = CATALOG.find_finish(finish_id).material.duplicate()
	material.uv1_scale = Vector3(size.x, size.y, 1)
	return material


func _refresh_items() -> void:
	for wall: WallView in _walls:
		wall.show_selection()
	for handle: WallHandle in _handles:
		handle.set_shown(Builder.is_room_panel_open)
	var layout := Room.layout
	for id: String in _views.keys():
		if layout.find(id) == null:
			_views[id].queue_free()
			_views.erase(id)
	for item in layout.items:
		if not item.id in _views:
			_views[item.id] = FURNITURE_VIEW.instantiate()
			_views[item.id].name = "%s_%s" % [item.data.id, item.id.left(4)]
			$Furniture.add_child(_views[item.id])
		_views[item.id].show_item(item, layout.transform_of(item), item.id == Builder.selected_id)
		_views[item.id].set_shown(not _is_on_cut_wall(item))
	_refresh_ghost()


func _is_on_cut_wall(item: PlacedItem) -> bool:
	if item.data.attachment == ItemData.Attachment.SURFACE:
		return _is_on_cut_wall(Room.layout.find(item.parent_id))
	return item.data.is_on_wall() and _cut_walls[item.wall]


func _refresh_ghost() -> void:
	var item := Builder.refused_drag
	if item == null and Builder.placing and Builder.has_spot:
		item = Builder.placing
	if _ghost and (item == null or _ghost.item.data != item.data):
		_ghost.queue_free()
		_ghost = null
	if item == null:
		return
	if _ghost == null:
		_ghost = FURNITURE_VIEW.instantiate()
		_ghost.name = "Ghost"
		add_child(_ghost)
	var is_refused := not PlacementRules.problem(Room.layout, item).is_empty()
	_ghost.show_item(item, Room.layout.transform_of(item), false, true, is_refused)
