class_name BuildPointer
extends Node3D
## Transforma mouse e toque em escolher, colocar e arrastar coisas no cômodo.
##
## O que não é tratado aqui, como arrastar o fundo, segue para a câmera.

const CLICK_DISTANCE := 6.0
const GHOST_REACH := 0.8
const RAY_LENGTH := 100.0

enum Drag { NOTHING, ITEM, WALL, GHOST }

var is_touch := false

var _drag := Drag.NOTHING
var _is_down := false
var _has_moved := false
var _pressed_at := Vector2.ZERO
var _dragged_wall := -1
var _wall_start: RoomLayout
var _ground_start := Vector3.ZERO
var _refusal := ""


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press_or_release(event.position, event.pressed, false)
	elif event is InputEventMouseMotion:
		_move(event.position)
	elif event is InputEventScreenTouch and event.index == 0:
		_press_or_release(event.position, event.pressed and not event.canceled, true)
	elif event is InputEventScreenDrag and event.index == 0:
		_move(event.position)
	if _drag != Drag.NOTHING:
		get_viewport().set_input_as_handled()


func _press_or_release(at: Vector2, pressed: bool, touch: bool) -> void:
	is_touch = touch
	if pressed:
		_is_down = true
		_has_moved = false
		_pressed_at = at
		_refusal = ""
		_drag = _start_drag(at)
		return
	if not _is_down:
		return
	_is_down = false
	if _has_moved:
		_finish_drag()
	elif _drag == Drag.NOTHING or _drag == Drag.GHOST:
		_click(at)
	_finish_input.call_deferred()


# Espera o fim do evento para que a câmera não receba um "soltar" que não é dela.
func _finish_input() -> void:
	_drag = Drag.NOTHING
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)


func _start_drag(at: Vector2) -> Drag:
	var hit := aim(at)
	if hit.is_handle:
		_dragged_wall = hit.wall
		_wall_start = Room.layout
		_ground_start = _ground_point(at)
		return Drag.WALL
	if Builder.placing:
		return Drag.GHOST if is_touch and _is_near_ghost(hit) else Drag.NOTHING
	return Drag.ITEM if hit.item_id and hit.item_id == Builder.selected_id else Drag.NOTHING


func _is_near_ghost(hit: PointerHit) -> bool:
	if not Builder.has_spot:
		return false
	var ghost := Room.layout.transform_of(Builder.placing).origin
	return Vector2(ghost.x, ghost.z).distance_to(Vector2(hit.point.x, hit.point.z)) < GHOST_REACH


func _move(at: Vector2) -> void:
	if not _is_down:
		if Builder.placing:
			Builder.move_placing(aim(at))
		else:
			_update_cursor(aim(at))
		return
	if not _has_moved:
		if at.distance_to(_pressed_at) < CLICK_DISTANCE:
			return
		_has_moved = true
		if _drag == Drag.ITEM or _drag == Drag.WALL:
			Room.begin_drag()
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_DRAG)
	match _drag:
		Drag.GHOST:
			Builder.move_placing(aim(at))
		Drag.ITEM:
			_drag_item(at)
		Drag.WALL:
			_drag_wall(at)


func _drag_item(at: Vector2) -> void:
	var item := Builder.selected()
	if item == null:
		return
	var moved := item.copy()
	var hit := _aim_at_wall(at, item.wall) if item.data.attachment == ItemData.Attachment.OPENING else aim(at, item.id)
	if not hit.place(Room.layout, moved, Builder.grid()):
		return
	_refusal = Room.drag(func(layout: RoomLayout) -> String:
		return RoomEdits.change(layout, item.id, {"position": moved.position, "wall": moved.wall, "parent_id": moved.parent_id})
	)
	Builder.refused_drag = moved if _refusal else null
	Builder.changed.emit()


func _drag_wall(at: Vector2) -> void:
	var outward := -RoomLayout.INWARDS[_dragged_wall]
	var moved := _ground_point(at) - _ground_start
	var distance := Vector2(moved.x, moved.z).dot(outward)
	_refusal = Room.drag(func(layout: RoomLayout) -> String:
		layout.area = _wall_start.area
		layout.items = _wall_start.copy().items
		return RoomEdits.move_wall(layout, _dragged_wall, distance)
	)


func _finish_drag() -> void:
	if _drag != Drag.ITEM and _drag != Drag.WALL:
		return
	if Builder.refused_drag:
		Builder.refused_drag = null
		Room.cancel_drag()
		Builder.changed.emit()
	else:
		Room.end_drag()
	if _refusal:
		Room.notice.emit(_refusal)


func _click(at: Vector2) -> void:
	var hit := aim(at)
	if Builder.placing:
		Builder.move_placing(hit)
		if not is_touch:
			Builder.confirm_placing()
	elif hit.wall >= 0 and hit.item_id.is_empty() and Builder.is_room_panel_open:
		Builder.select_wall(hit.wall)
	else:
		Builder.select(hit.item_id)


func _update_cursor(hit: PointerHit) -> void:
	var shape := DisplayServer.CURSOR_ARROW
	if hit.is_handle:
		shape = DisplayServer.CURSOR_MOVE
	elif hit.item_id:
		shape = DisplayServer.CURSOR_DRAG if hit.item_id == Builder.selected_id else DisplayServer.CURSOR_POINTING_HAND
	DisplayServer.cursor_set_shape(shape)


## Descobre o que está embaixo do ponteiro, sem contar [param ignored_id] e o que está em cima dele.
func aim(at: Vector2, ignored_id := "") -> PointerHit:
	var camera := get_viewport().get_camera_3d()
	var from := camera.project_ray_origin(at)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(at) * RAY_LENGTH)
	query.exclude = _bodies_of(ignored_id)
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return PointerHit.on_floor(_ground_point(at))
	var hit := PointerHit.on_floor(found.position)
	var thing: Node = found.collider.get_meta("thing")
	if thing is FurnitureView:
		hit.item_id = thing.item.id
		if thing.item.data.is_on_wall():
			hit.wall = thing.item.wall
	elif thing is WallView:
		hit.wall = thing.wall
	elif thing is WallHandle:
		hit.wall = thing.wall
		hit.is_handle = true
	return hit


func _aim_at_wall(at: Vector2, wall: int) -> PointerHit:
	var camera := get_viewport().get_camera_3d()
	var inward := RoomLayout.INWARDS[wall]
	var start := Room.layout.wall_start(wall)
	var plane := Plane(Vector3(inward.x, 0, inward.y), Vector3(start.x, 0, start.y))
	var point: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	var hit := PointerHit.new()
	if point != null:
		hit.point = point
		hit.wall = wall
	return hit


func _bodies_of(id: String) -> Array[RID]:
	var bodies: Array[RID] = []
	if id:
		var ids := Room.layout.items_on(id).map(func(item: PlacedItem) -> String: return item.id)
		for view: FurnitureView in get_tree().get_nodes_in_group("furniture"):
			if view.item.id == id or view.item.id in ids:
				bodies.append_array(view.bodies())
	return bodies


func _ground_point(at: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var point: Variant = Plane.PLANE_XZ.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	return point if point != null else Vector3.ZERO
