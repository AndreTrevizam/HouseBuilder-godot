extends Node3D
## Liga as partes do jogo e alterna entre montar e fotografar.

const FLASH_SECONDS := 0.12

var _is_photo_mode := false

@onready var _hud: Hud = $Interface/Hud
@onready var _photo_bar := _hud.get_node("%PhotoBar")
@onready var _build_camera: BuildCamera = $BuildCamera
@onready var _inside_camera: InsideCamera = $InsideCamera


func _ready() -> void:
	_inside_camera.joystick = _hud.get_node("%Joystick")
	_inside_camera.mouse_captured.connect(func(is_captured: bool) -> void: _hud.show_inside_help(true, is_captured))
	_hud.photo_mode_changed.connect(_set_photo_mode)
	_hud.covered_height_changed.connect(func(pixels: float) -> void: _build_camera.covered_height = pixels)
	_hud.announce_covered_height()
	_photo_bar.camera_chosen.connect(_look_from_inside)
	_photo_bar.filter_chosen.connect(func(filter: PhotoFilter) -> void: filter.apply_to($PhotoFilter/Effect.material))
	_photo_bar.capture_requested.connect(_take_photo)


func _set_photo_mode(is_on: bool) -> void:
	_is_photo_mode = is_on
	_look_from_inside(false)
	_build_camera.is_photo = is_on
	$PhotoFilter.visible = is_on
	$BuildPointer.set_process_unhandled_input(not is_on)
	Builder.set_process_unhandled_key_input(not is_on)
	_hud.show_photo_mode(is_on)


func _look_from_inside(is_inside: bool) -> void:
	get_viewport().gui_release_focus()
	if is_inside:
		_inside_camera.enter()
	else:
		_inside_camera.leave()
		_build_camera.make_current()
	$RoomView.is_seen_from_inside = is_inside
	_hud.show_inside_help(is_inside)


func _take_photo() -> void:
	$Interface.hide()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	$Interface.show()
	$Interface/Flash.show()
	await get_tree().create_timer(FLASH_SECONDS).timeout
	$Interface/Flash.hide()
	_hud.get_node("%PhotoPreview").show_photo(image)


func _unhandled_input(event: InputEvent) -> void:
	if _is_photo_mode and event.is_action_pressed("ui_cancel"):
		_set_photo_mode(false)
		get_viewport().set_input_as_handled()
