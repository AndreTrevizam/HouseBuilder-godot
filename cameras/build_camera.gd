class_name BuildCamera
extends Camera3D
## Câmera que gira em volta do cômodo.
##
## Mouse: arrastar com o esquerdo desloca, com o direito gira, a roda aproxima.
## Toque: um dedo gira, dois dedos aproximam e deslocam.

const TARGET_HEIGHT := 0.9
const PAN_MARGIN := 2.0
const MAX_DISTANCE := 25.0
const ZOOM_STEP := 0.95
const SMOOTHNESS := 14.0
const START_YAW := 0.6556
const START_POLAR := 1.0461

## No modo foto a câmera chega mais perto e mais baixo.
var is_photo := false
## Quantos pixels da parte de baixo da tela estão cobertos pela interface.
var covered_height := 0.0:
	set(value):
		covered_height = value
		set_process(true)

var _target := Vector3.ZERO
var _yaw := 0.0
var _polar := 0.0
var _distance := 10.0
var _shown_target := Vector3.ZERO
var _shown_yaw := 0.0
var _shown_polar := 0.0
var _shown_distance := 10.0
var _room_center := Vector2.ZERO
var _fingers: Dictionary[int, Vector2] = {}


func _ready() -> void:
	Room.loaded.connect(frame_room)
	Room.layout_changed.connect(_follow_room_center)
	get_viewport().size_changed.connect(frame_room)
	frame_room()


## Volta para a vista inicial, com o cômodo inteiro na tela.
func frame_room() -> void:
	var area := Room.layout.area
	var screen := get_viewport().get_visible_rect().size
	var radius := maxf(maxf(area.size.x, area.size.y), Room.layout.ceiling_height) * 1.05
	var fit := radius / sin(deg_to_rad(fov) / 2.0)
	if screen.x < screen.y:
		fit /= maxf(screen.x / screen.y, 0.55)
	_room_center = area.get_center()
	_target = Vector3(_room_center.x, TARGET_HEIGHT, _room_center.y)
	_distance = clampf(fit, _min_distance(), MAX_DISTANCE)
	_yaw = START_YAW
	_polar = START_POLAR
	_move_to_goal(1.0)


func _follow_room_center() -> void:
	if Room.is_dragging():
		return
	var center := Room.layout.area.get_center()
	var moved := center - _room_center
	_room_center = center
	_target += Vector3(moved.x, 0, moved.y)
	set_process(true)


func _unhandled_input(event: InputEvent) -> void:
	if not current or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_orbit(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_pan(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_zoom(1.0 + event.relative.y * 0.01)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / ZOOM_STEP)
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / event.factor)
	elif event is InputEventPanGesture:
		_zoom(1.0 + event.delta.y * 0.03)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag and event.index in _fingers:
		_drag_finger(event)


func _drag_finger(event: InputEventScreenDrag) -> void:
	if _fingers.size() == 1:
		_orbit(event.relative)
	elif _fingers.size() == 2:
		var before := _fingers.values()
		_fingers[event.index] = event.position
		var after := _fingers.values()
		_zoom(before[0].distance_to(before[1]) / maxf(1.0, after[0].distance_to(after[1])))
		_pan((after[0] + after[1] - before[0] - before[1]) / 2.0)
	_fingers[event.index] = event.position


func _orbit(pixels: Vector2) -> void:
	var turn := pixels * TAU / get_viewport().get_visible_rect().size.y
	_yaw -= turn.x
	_polar = clampf(_polar - turn.y, deg_to_rad(5.0 if is_photo else 15.0), deg_to_rad(88.0 if is_photo else 80.0))
	set_process(true)


func _pan(pixels: Vector2) -> void:
	var meters := pixels * _meters_per_pixel()
	var right := Vector3.RIGHT.rotated(Vector3.UP, _yaw)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	_target += forward * meters.y - right * meters.x
	var limits := Room.layout.area.grow(PAN_MARGIN)
	_target.x = clampf(_target.x, limits.position.x, limits.end.x)
	_target.z = clampf(_target.z, limits.position.y, limits.end.y)
	set_process(true)


func _zoom(factor: float) -> void:
	_distance = clampf(_distance * factor, _min_distance(), MAX_DISTANCE)
	set_process(true)


func _min_distance() -> float:
	return 2.0 if is_photo else 3.0


func _meters_per_pixel() -> float:
	return 2.0 * _distance * tan(deg_to_rad(fov) / 2.0) / get_viewport().get_visible_rect().size.y


func _process(delta: float) -> void:
	_move_to_goal(1.0 - exp(-SMOOTHNESS * minf(delta, 0.1)))


func _move_to_goal(weight: float) -> void:
	_shown_target = _shown_target.lerp(_target, weight)
	_shown_yaw = lerpf(_shown_yaw, _yaw, weight)
	_shown_polar = lerpf(_shown_polar, _polar, weight)
	_shown_distance = lerpf(_shown_distance, _distance, weight)
	v_offset = lerpf(v_offset, -covered_height / 2.0 * _meters_per_pixel(), weight)
	var direction := Vector3.UP.rotated(Vector3.RIGHT, _shown_polar).rotated(Vector3.UP, _shown_yaw)
	look_at_from_position(_shown_target + direction * _shown_distance, _shown_target)
	var is_settled := (
		_shown_target.distance_to(_target) < 0.001 and absf(_shown_yaw - _yaw) < 0.0005
		and absf(_shown_polar - _polar) < 0.0005 and absf(_shown_distance - _distance) < 0.001
		and absf(v_offset + covered_height / 2.0 * _meters_per_pixel()) < 0.001
	)
	set_process(not is_settled)
