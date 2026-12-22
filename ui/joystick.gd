class_name Joystick
extends TextureRect
## Controle de toque para andar dentro do cômodo.

const REACH := 56.0

## Direção escolhida, com comprimento de 0 a 1; y positivo é para trás.
var direction := Vector2.ZERO

var _finger := -1


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_let_go()
	elif event is InputEventScreenTouch:
		if event.pressed and _finger < 0 and get_global_rect().has_point(event.position):
			_finger = event.index
			_push(event.position)
		elif not event.pressed and event.index == _finger:
			_let_go()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _finger:
		_push(event.position)


func _push(at: Vector2) -> void:
	direction = ((at - get_global_rect().get_center()) / REACH).limit_length()
	$Knob.position = size / 2.0 + direction * REACH - $Knob.size / 2.0
	get_viewport().set_input_as_handled()


func _let_go() -> void:
	_finger = -1
	direction = Vector2.ZERO
	$Knob.position = size / 2.0 - $Knob.size / 2.0
