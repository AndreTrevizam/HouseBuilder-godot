class_name InsideCamera
extends Camera3D
## Câmera na altura dos olhos, para andar dentro do cômodo.
##
## O clique prende o mouse para olhar em volta; Esc solta. No toque, arrastar olha.

signal mouse_captured(is_captured: bool)

const EYE_HEIGHT := 1.6
const WALK_SPEED := 1.5
const LOOK_SPEED := 0.0045
const MAX_PITCH := deg_to_rad(80)
const START_PITCH := deg_to_rad(-8)

var joystick: Joystick

var _was_captured := false


func _ready() -> void:
	set_process(false)


func enter() -> void:
	var start := Walker.find_start(Room.layout)
	var to_center := Room.layout.area.get_center() - start
	position = Vector3(start.x, EYE_HEIGHT, start.y)
	rotation = Vector3(START_PITCH, atan2(-to_center.x, -to_center.y) if to_center.length() > 0.1 else 0.0, 0)
	make_current()
	set_process(true)


func leave() -> void:
	set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_check_capture()


func _process(delta: float) -> void:
	_check_capture()
	var direction := Input.get_vector("walk_left", "walk_right", "walk_forward", "walk_back") + joystick.direction
	var step := direction.limit_length().rotated(-rotation.y) * WALK_SPEED * minf(delta, 0.1)
	var spot := Walker.walk(Room.layout, Vector2(position.x, position.z), step)
	position = Vector3(spot.x, EYE_HEIGHT, spot.y)


# No navegador o próprio Esc solta o mouse sem avisar o jogo, então é preciso conferir.
func _check_capture() -> void:
	var is_captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if is_captured != _was_captured:
		_was_captured = is_captured
		mouse_captured.emit(is_captured)


func _unhandled_input(event: InputEvent) -> void:
	if not current or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.screen_relative)
	elif event is InputEventScreenDrag:
		_look(event.relative)
	elif event.is_action_pressed("ui_cancel") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()


func _look(pixels: Vector2) -> void:
	rotation.y -= pixels.x * LOOK_SPEED
	rotation.x = clampf(rotation.x - pixels.y * LOOK_SPEED, -MAX_PITCH, MAX_PITCH)
