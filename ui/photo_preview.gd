extends ColorRect
## Mostra a foto tirada e deixa baixar.

const MARGIN := Vector2(96, 260)
const MAX_SIZE := Vector2(860, 560)

var _image: Image
var _filename := ""


func _ready() -> void:
	%Close.pressed.connect(hide)
	%Download.pressed.connect(func() -> void: DeviceFiles.save(_image.save_png_to_buffer(), _filename, "image/png"))


func show_photo(image: Image) -> void:
	_image = image
	var now := Time.get_datetime_dict_from_system()
	_filename = "cantinho-%04d-%02d-%02d-%02d%02d.png" % [now.year, now.month, now.day, now.hour, now.minute]
	%Picture.texture = ImageTexture.create_from_image(image)
	var room := (get_viewport_rect().size - MARGIN).min(MAX_SIZE)
	var photo := Vector2(image.get_size())
	%Picture.custom_minimum_size = photo * minf(room.x / photo.x, room.y / photo.y)
	show()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
